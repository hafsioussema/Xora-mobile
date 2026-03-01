import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:promptchain_mobile/models/collection_detail_model.dart';
import 'package:promptchain_mobile/models/opensea_nft_model.dart';
import 'package:promptchain_mobile/services/opensea_service.dart';
import 'package:promptchain_mobile/theme/app_theme.dart';
import 'package:promptchain_mobile/widgets/animated_background.dart';
import 'package:url_launcher/url_launcher.dart';

class CollectionScreen extends StatefulWidget {
  final String slug;

  const CollectionScreen({super.key, required this.slug});

  @override
  State<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends State<CollectionScreen> {
  final OpenSeaService _openSeaService = OpenSeaService();
  final ScrollController _scrollController = ScrollController();

  CollectionDetailModel? _collection;
  bool _loadingCollection = true;

  List<OpenSeaNftModel> _nfts = [];
  bool _loadingNfts = true;
  String? _nextCursor;
  bool _isLoadingMore = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadData();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    // 1. Load details
    _openSeaService.fetchCollectionDetail(widget.slug).then((detail) {
      if (mounted) {
        setState(() {
          _collection = detail;
          _loadingCollection = false;
        });
      }
    });

    // 2. Load NFTs
    _fetchNFTs(reset: true);
  }

  Future<void> _fetchNFTs({bool reset = false}) async {
    if (reset) {
      if (!mounted) return;
      setState(() {
        _loadingNfts = true;
        _nfts = [];
        _nextCursor = null;
      });
    } else {
      setState(() => _isLoadingMore = true);
    }

    try {
      final result = await _openSeaService.fetchNFTs(
        collectionSlug: widget.slug,
        nextCursor: reset ? null : _nextCursor,
      );

      if (!mounted) return;
      setState(() {
        if (reset) {
          _nfts = result.nfts;
        } else {
          _nfts.addAll(result.nfts);
        }
        _nextCursor = result.nextCursor;
        _loadingNfts = false;
        _isLoadingMore = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _loadingNfts = false;
          _isLoadingMore = false;
        });
      }
    }
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
      if (!_loadingNfts && !_isLoadingMore && _nextCursor != null) {
        _fetchNFTs();
      }
    }
  }

  Future<void> _openPermalink(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Container(
          margin: const EdgeInsets.only(left: 8),
          child: IconButton(
            icon: const Icon(LucideIcons.arrowLeft, color: Colors.white),
            onPressed: () => Navigator.pop(context),
            style: IconButton.styleFrom(
              backgroundColor: Colors.black.withOpacity(0.3),
              shape: const CircleBorder(),
            ),
          ),
        ),
      ),
      body: Stack(
        children: [
          const AnimatedBackground(),
          
          // Content
          CustomScrollView(
            controller: _scrollController,
            slivers: [
              // ── Banner & Header ──
              SliverToBoxAdapter(child: _buildHeader()),

              // ── Stats Row ──
              if (_collection != null)
                SliverToBoxAdapter(child: _buildStats()),

              // ── Tabs / Grid Title ──
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
                  child: Text(
                    'ITEMS',
                    style: GoogleFonts.spaceGrotesk(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
              ),

              // ── NFT Grid ──
              _loadingNfts
                  ? const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.all(40),
                        child: Center(child: CircularProgressIndicator(color: AppTheme.neonCyan)),
                      ),
                    )
                  : _nfts.isEmpty
                      ? const SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.all(40),
                            child: Center(
                              child: Text(
                                'No items found',
                                style: TextStyle(color: AppTheme.textSecondary),
                              ),
                            ),
                          ),
                        )
                      : SliverPadding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                          sliver: SliverGrid(
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              childAspectRatio: 0.75,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                            ),
                            delegate: SliverChildBuilderDelegate(
                              (context, index) => _buildNftCard(_nfts[index]),
                              childCount: _nfts.length,
                            ),
                          ),
                        ),

              if (_isLoadingMore)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Center(child: CircularProgressIndicator(color: AppTheme.neonCyan)),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    if (_loadingCollection) {
      return Container(height: 300, color: Colors.black12);
    }
    final col = _collection!;
    return Stack(
      children: [
        // Banner
        Container(
          height: 220,
          decoration: BoxDecoration(
            color: AppTheme.bgSecondary,
            image: col.banner.isNotEmpty
                ? DecorationImage(image: NetworkImage(col.banner), fit: BoxFit.cover)
                : null,
          ),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withOpacity(0.3),
                  Colors.black.withOpacity(0.8),
                ],
              ),
            ),
          ),
        ),
        
        // Info
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 160, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Profile Image
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white, width: 3),
                  color: AppTheme.bgTertiary,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(13),
                  child: col.image.isNotEmpty
                      ? Image.network(
                          col.image,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _avatarFallback(col.name),
                        )
                      : _avatarFallback(col.name),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                col.name,
                style: GoogleFonts.spaceGrotesk(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 24,
                ),
              ),
              if (col.owner.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(
                    children: [
                      Text(
                        'By ',
                        style: GoogleFonts.inter(color: AppTheme.textSecondary, fontSize: 13),
                      ),
                      Text(
                        col.owner.length > 10 ? '${col.owner.substring(0, 6)}...${col.owner.substring(col.owner.length - 4)}' : col.owner,
                        style: GoogleFonts.inter(
                          color: AppTheme.neonCyan,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              if (col.description.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    col.description,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      color: AppTheme.textSecondary,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStats() {
    final col = _collection!;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: AppTheme.glassBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.glassBorder),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildStatItem('Floor', '${col.floorPrice.toStringAsFixed(2)} ETH'),
          _buildVerticalDivider(),
          _buildStatItem('Volume', '${_formatVolume(col.totalVolume)} ETH'),
          _buildVerticalDivider(),
          _buildStatItem('Owners', '${_formatCompact(col.owners)}'),
          _buildVerticalDivider(),
          _buildStatItem('Items', '${_formatCompact(col.totalSupply)}'),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: GoogleFonts.spaceGrotesk(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label.toUpperCase(),
          style: GoogleFonts.inter(
            color: AppTheme.textTertiary,
            fontSize: 10,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }

  Widget _buildVerticalDivider() {
    return Container(
      height: 30,
      width: 1,
      color: AppTheme.glassBorder,
    );
  }

  // ── Utils ──

  String _formatVolume(double vol) {
    if (vol >= 1000) return _formatCompact(vol.toInt());
    return vol.toStringAsFixed(1);
  }

  String _formatCompact(int num) {
    if (num >= 1000000) return '${(num / 1000000).toStringAsFixed(1)}M';
    if (num >= 1000) return '${(num / 1000).toStringAsFixed(1)}K';
    return num.toString();
  }

  Widget _avatarFallback(String name) {
    return Container(
      color: AppTheme.bgTertiary,
      child: Center(
        child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : '?',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 24),
        ),
      ),
    );
  }

  // Reuse card from explore (simplified)
  Widget _buildNftCard(OpenSeaNftModel nft) {
    return GestureDetector(
      onTap: () {
        if (nft.permalink.isNotEmpty) _openPermalink(nft.permalink);
      },
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.glassBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.glassBorder),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  nft.imageUrl.isNotEmpty
                      ? Image.network(
                          nft.imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(color: AppTheme.bgTertiary),
                        )
                      : Container(color: AppTheme.bgTertiary),
                  Positioned(
                    bottom: 0, left: 0, right: 0, height: 40,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter, end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Colors.black.withOpacity(0.6)],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.cardSurface.withOpacity(0.4),
                border: const Border(top: BorderSide(color: AppTheme.glassBorder)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nft.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.spaceGrotesk(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
