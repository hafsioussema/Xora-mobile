import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:promptchain_mobile/models/opensea_nft_model.dart';
import 'package:promptchain_mobile/services/opensea_service.dart';
import 'package:promptchain_mobile/theme/app_theme.dart';
import 'package:promptchain_mobile/widgets/animated_background.dart'; // Import AnimatedBackground
import 'package:url_launcher/url_launcher.dart';

/// Top collections – mirrors the web's TOP_COLLECTIONS list.
class _Collection {
  final String name;
  final String slug;
  String image; // will be populated from OpenSea API
  _Collection({required this.name, required this.slug, this.image = ''});
}

final List<_Collection> _topCollections = [
  _Collection(name: 'Bored Ape', slug: 'boredapeyachtclub'),
  _Collection(name: 'CryptoPunks', slug: 'cryptopunks'),
  _Collection(name: 'Azuki', slug: 'azuki'),
  _Collection(name: 'Mutant Ape', slug: 'mutant-ape-yacht-club'),
  _Collection(name: 'Doodles', slug: 'doodles-official'),
  _Collection(name: 'Clone X', slug: 'clonex'),
  _Collection(name: 'Meebits', slug: 'meebits'),
  _Collection(name: 'Pudgy Penguins', slug: 'pudgypenguins'),
];

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final OpenSeaService _openSeaService = OpenSeaService();
  final ScrollController _scrollController = ScrollController();

  List<OpenSeaNftModel> _nfts = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _error;
  String? _nextCursor;
  String _selectedSlug = _topCollections[0].slug;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _fetchCollectionImages();
    _fetchNFTs(reset: true);
  }

  /// Fetch real collection images from OpenSea via the backend proxy
  Future<void> _fetchCollectionImages() async {
    for (final col in _topCollections) {
      try {
        final info = await _openSeaService.fetchCollectionInfo(col.slug);
        if (info['image_url'] != null && info['image_url']!.isNotEmpty) {
          if (mounted) {
            setState(() {
              col.image = info['image_url']!;
            });
          }
        }
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
      if (!_isLoading && !_isLoadingMore && _nextCursor != null) {
        _fetchNFTs();
      }
    }
  }

  Future<void> _fetchNFTs({bool reset = false}) async {
    if (reset) {
      setState(() {
        _isLoading = true;
        _error = null;
        _nfts = [];
        _nextCursor = null;
      });
    } else {
      setState(() => _isLoadingMore = true);
    }

    try {
      final result = await _openSeaService.fetchNFTs(
        collectionSlug: _selectedSlug,
        nextCursor: reset ? null : _nextCursor,
      );

      setState(() {
        if (reset) {
          _nfts = result.nfts;
        } else {
          _nfts.addAll(result.nfts);
        }
        _nextCursor = result.nextCursor;
        _isLoading = false;
        _isLoadingMore = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Failed to load NFTs. Please try again.';
        _isLoading = false;
        _isLoadingMore = false;
      });
    }
  }

  void _selectCollection(String slug) {
    if (_selectedSlug == slug) return;
    setState(() => _selectedSlug = slug);
    _fetchNFTs(reset: true);
  }

  Future<void> _openPermalink(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  // ─────────────────────────────────────────────────
  //  BUILD
  // ─────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent, // Transparent to show background if needed, but Stack covers it
      extendBodyBehindAppBar: true, // Allow body to go behind AppBar for glass effect
      appBar: AppBar(
        backgroundColor: AppTheme.bgPrimary.withOpacity(0.7), // Semi-transparent
        elevation: 0,
        flexibleSpace: ClipRRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(color: Colors.transparent),
          ),
        ),
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'EXPLORE NFTS',
          style: GoogleFonts.spaceGrotesk(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 20,
            letterSpacing: 2.0, // More spacing for premium look
          ),
        ),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          // 0. Animated Background (Particle Mesh)
          const AnimatedBackground(),

          // 1. Content
          SafeArea(
            child: Column(
              children: [
                // ── Collection chips ──
                _buildCollectionSelector(),
                // ── NFT grid ──
                Expanded(child: _buildContent()),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Collection horizontal scroll ───
  Widget _buildCollectionSelector() {
    return Container(
      height: 110,
      padding: const EdgeInsets.only(top: 10, bottom: 10),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _topCollections.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final col = _topCollections[index];
          final isSelected = col.slug == _selectedSlug;
          return GestureDetector(
            onTap: () => _selectCollection(col.slug),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
              width: 85,
              decoration: BoxDecoration(
                color: isSelected
                    ? AppTheme.neonCyan.withOpacity(0.15)
                    : AppTheme.glassBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected
                      ? AppTheme.neonCyan
                      : AppTheme.glassBorder,
                  width: isSelected ? 1.5 : 1,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: AppTheme.neonCyan.withOpacity(0.3),
                          blurRadius: 12,
                          spreadRadius: -2,
                          offset: const Offset(0, 4),
                        )
                      ]
                    : [],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(2), // Gradient border padding
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: isSelected
                          ? const LinearGradient(
                              colors: [AppTheme.neonCyan, AppTheme.neonPurple],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            )
                          : null,
                    ),
                    child: Container(
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppTheme.cardSurface, // Inner bg
                      ),
                      padding: const EdgeInsets.all(2),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(50),
                        child: col.image.isNotEmpty
                            ? Image.network(
                                col.image,
                                width: 38,
                                height: 38,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => CircleAvatar(
                                  radius: 19,
                                  backgroundColor: AppTheme.bgTertiary,
                                  child: Text(
                                    col.name[0],
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              )
                            : CircleAvatar(
                                radius: 19,
                                backgroundColor: AppTheme.bgTertiary,
                                child: Text(
                                  col.name[0],
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                ),
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    col.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      color: isSelected ? AppTheme.neonCyan : AppTheme.textSecondary,
                      fontSize: 11,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ─── Main content area ───
  Widget _buildContent() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.neonCyan),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.neonMagenta.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(LucideIcons.alertTriangle, color: AppTheme.neonMagenta, size: 32),
              ),
              const SizedBox(height: 16),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () => _fetchNFTs(reset: true),
                icon: const Icon(LucideIcons.refreshCw, size: 16),
                label: const Text('RETRY'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.neonCyan,
                  foregroundColor: Colors.black,
                  elevation: 0,
                  shadowColor: AppTheme.neonCyan.withOpacity(0.5),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  textStyle: GoogleFonts.spaceGrotesk(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_nfts.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(LucideIcons.searchX, color: AppTheme.textTertiary, size: 48),
            const SizedBox(height: 16),
            const Text(
              'No NFTs found',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 16),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => _fetchNFTs(reset: true),
            color: AppTheme.neonCyan,
            backgroundColor: AppTheme.bgSecondary,
            displacement: 20,
            child: GridView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 0.75, // Slightly taller for better layout
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
              ),
              itemCount: _nfts.length,
              itemBuilder: (context, index) {
                return _buildNftCard(_nfts[index]);
              },
            ),
          ),
        ),
        if (_isLoadingMore)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: const Center(
              child: CircularProgressIndicator(color: AppTheme.neonCyan, strokeWidth: 3),
            ),
          ),
      ],
    );
  }

  // ─── Single NFT card ───
  Widget _buildNftCard(OpenSeaNftModel nft) {
    return GestureDetector(
      onTap: () {
        if (nft.permalink.isNotEmpty) _openPermalink(nft.permalink);
      },
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.glassBg, // Glass effect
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
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5), // Frosted glass
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Image ──
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    nft.imageUrl.isNotEmpty
                        ? Image.network(
                            nft.imageUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => _imagePlaceholder(),
                            loadingBuilder: (context, child, loadingProgress) {
                              if (loadingProgress == null) return child;
                              return Center(
                                child: CircularProgressIndicator(
                                  value: loadingProgress.expectedTotalBytes != null
                                      ? loadingProgress.cumulativeBytesLoaded /
                                          loadingProgress.expectedTotalBytes!
                                      : null,
                                  color: AppTheme.neonCyan.withOpacity(0.5),
                                  strokeWidth: 2,
                                ),
                              );
                            },
                          )
                        : _imagePlaceholder(),
                    
                    // Gradient overlay at bottom of image
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      height: 40,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.black.withOpacity(0.6),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // ── Info ──
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.cardSurface.withOpacity(0.4),
                  border: const Border(top: BorderSide(color: AppTheme.glassBorder)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Collection name (like web's nftCollection)
                    Text(
                      nft.collectionName.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        color: AppTheme.neonCyan,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 4),
                    // NFT name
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
      ),
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      color: AppTheme.bgTertiary,
      child: Center(
        child: Icon(LucideIcons.image, color: Colors.white.withOpacity(0.2), size: 32),
      ),
    );
  }
}
