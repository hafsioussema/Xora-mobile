import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:promptchain_mobile/models/opensea_nft_model.dart';
import 'package:promptchain_mobile/screens/explore/collection_screen.dart';
import 'package:promptchain_mobile/services/opensea_service.dart';
import 'package:promptchain_mobile/theme/app_theme.dart';
import 'package:promptchain_mobile/widgets/animated_background.dart';
import 'package:url_launcher/url_launcher.dart';

const int _kFetchBatch = 5;   // Collections fetched per scroll batch
const int _kRenderBatch = 20; // NFTs revealed per scroll tick

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final OpenSeaService _openSeaService = OpenSeaService();
  final ScrollController _scrollController = ScrollController();

  // Collections
  List<TopCollection> _collections = [];
  bool _collectionsLoading = true;

  // NFTs — master pool
  List<OpenSeaNftModel> _allNfts = [];
  int _visibleCount = _kRenderBatch;
  int _fetchedIndex = 0;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _isFetchingLocked = false;
  String? _error;

  // Scroll-to-top
  bool _showScrollTop = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadCollections();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  // ── Load top collections, then initial NFTs ──
  Future<void> _loadCollections() async {
    setState(() => _collectionsLoading = true);

    try {
      final collections = await _openSeaService.fetchTopCollections(limit: 50);
      if (!mounted) return;
      setState(() {
        _collections = collections;
        _collectionsLoading = false;
      });

      if (collections.isNotEmpty) {
        _fetchInitialNFTs();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _collectionsLoading = false;
        _error = 'Failed to load collections';
        _isLoading = false;
      });
    }
  }

  // ── Fetch first batch of NFTs ──
  Future<void> _fetchInitialNFTs() async {
    setState(() {
      _isLoading = true;
      _error = null;
      _allNfts = [];
      _visibleCount = _kRenderBatch;
      _fetchedIndex = 0;
    });

    try {
      final batch = _collections.take(_kFetchBatch).toList();
      final results = await Future.wait(
        batch.map((col) => _openSeaService
            .fetchNFTs(collectionSlug: col.slug)
            .catchError((_) => OpenSeaFetchResult(nfts: [], nextCursor: null))),
      );

      final merged = results.expand((r) => r.nfts).toList();
      _shuffle(merged);

      if (!mounted) return;
      setState(() {
        _allNfts = merged;
        _fetchedIndex = batch.length;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Failed to load NFTs';
        _isLoading = false;
      });
    }
  }

  // ── Fetch next batch of collections' NFTs ──
  Future<void> _fetchNextBatch() async {
    if (_isFetchingLocked || _fetchedIndex >= _collections.length) return;
    _isFetchingLocked = true;
    setState(() => _isLoadingMore = true);

    try {
      final batch = _collections
          .skip(_fetchedIndex)
          .take(_kFetchBatch)
          .toList();

      final results = await Future.wait(
        batch.map((col) => _openSeaService
            .fetchNFTs(collectionSlug: col.slug)
            .catchError((_) => OpenSeaFetchResult(nfts: [], nextCursor: null))),
      );

      final newNfts = results.expand((r) => r.nfts).toList();
      _shuffle(newNfts);

      if (!mounted) return;
      setState(() {
        _allNfts.addAll(newNfts);
        _fetchedIndex += batch.length;
        _visibleCount = _visibleCount + _kRenderBatch;
        _isLoadingMore = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingMore = false);
    } finally {
      _isFetchingLocked = false;
    }
  }

  void _shuffle(List list) {
    final rng = Random();
    for (var i = list.length - 1; i > 0; i--) {
      final j = rng.nextInt(i + 1);
      final tmp = list[i];
      list[i] = list[j];
      list[j] = tmp;
    }
  }

  void _onScroll() {
    final pos = _scrollController.position;
    // Show/hide scroll-to-top
    if (mounted) {
      final show = pos.pixels > 600;
      if (show != _showScrollTop) setState(() => _showScrollTop = show);
    }

    // Infinite scroll trigger
    if (pos.pixels >= pos.maxScrollExtent - 400) {
      final hasMoreToRender = _visibleCount < _allNfts.length;
      final hasMoreToFetch = _fetchedIndex < _collections.length;

      if (hasMoreToRender) {
        setState(() {
          _visibleCount = (_visibleCount + _kRenderBatch).clamp(0, _allNfts.length);
        });
      } else if (hasMoreToFetch && !_isFetchingLocked) {
        _fetchNextBatch();
      }
    }
  }

  Future<void> _openPermalink(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  // ─────────────────────────────────────────────
  //  BUILD
  // ─────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final visibleNfts = _allNfts.take(_visibleCount).toList();
    final hasMore = _visibleCount < _allNfts.length || _fetchedIndex < _collections.length;

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: AppTheme.bgPrimary.withOpacity(0.7),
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
            letterSpacing: 2.0,
          ),
        ),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          const AnimatedBackground(),
          SafeArea(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: AppTheme.neonCyan),
                  )
                : _error != null
                    ? _buildError()
                    : RefreshIndicator(
                        onRefresh: () async {
                          await _loadCollections();
                        },
                        color: AppTheme.neonCyan,
                        backgroundColor: AppTheme.bgSecondary,
                        child: CustomScrollView(
                          controller: _scrollController,
                          slivers: [
                            // ── Top Collections ──
                            SliverToBoxAdapter(child: _buildCollectionsRow()),

                            // ── Section Title ──
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'ALL NFTs',
                                      style: GoogleFonts.spaceGrotesk(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 18,
                                      ),
                                    ),
                                    Text(
                                      '${visibleNfts.length} / ${_allNfts.length}',
                                      style: GoogleFonts.inter(
                                        color: AppTheme.textTertiary,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            // ── NFT Grid ──
                            visibleNfts.isEmpty
                                ? SliverToBoxAdapter(child: _buildEmpty())
                                : SliverPadding(
                                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                                    sliver: SliverGrid(
                                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 2,
                                        childAspectRatio: 0.75,
                                        crossAxisSpacing: 12,
                                        mainAxisSpacing: 12,
                                      ),
                                      delegate: SliverChildBuilderDelegate(
                                        (context, index) => _buildNftCard(visibleNfts[index]),
                                        childCount: visibleNfts.length,
                                      ),
                                    ),
                                  ),

                            // ── Loading More ──
                            if (_isLoadingMore)
                              const SliverToBoxAdapter(
                                child: Padding(
                                  padding: EdgeInsets.all(24),
                                  child: Center(
                                    child: CircularProgressIndicator(
                                      color: AppTheme.neonCyan,
                                      strokeWidth: 2,
                                    ),
                                  ),
                                ),
                              ),

                            // ── End message ──
                            if (!hasMore && _allNfts.isNotEmpty)
                              SliverToBoxAdapter(
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Center(
                                    child: Text(
                                      'All ${_allNfts.length} NFTs loaded',
                                      style: GoogleFonts.inter(
                                        color: AppTheme.textTertiary,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
          ),

          // ── Scroll to top FAB ──
          if (_showScrollTop)
            Positioned(
              bottom: 24,
              right: 24,
              child: GestureDetector(
                onTap: () => _scrollController.animateTo(
                  0,
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeInOut,
                ),
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppTheme.bgPrimary.withOpacity(0.85),
                    border: Border.all(color: AppTheme.neonCyan.withOpacity(0.4)),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.neonCyan.withOpacity(0.2),
                        blurRadius: 16,
                      ),
                    ],
                  ),
                  child: const Icon(LucideIcons.chevronUp, color: AppTheme.neonCyan, size: 22),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ── Top Collections horizontal row ──
  Widget _buildCollectionsRow() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Text(
            'Top Collections',
            style: GoogleFonts.spaceGrotesk(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
        ),
        SizedBox(
          height: 100,
          child: _collectionsLoading
              ? ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: 8,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, __) => Container(
                    width: 72,
                    decoration: BoxDecoration(
                      color: AppTheme.bgTertiary.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                )
              : ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _collections.length.clamp(0, 10),
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (context, index) {
                    final col = _collections[index];
                    return GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => CollectionScreen(slug: col.slug),
                          ),
                        );
                      },
                      child: Container(
                        width: 72,
                        decoration: BoxDecoration(
                          color: AppTheme.glassBg,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppTheme.glassBorder),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(50),
                              child: col.image.isNotEmpty
                                  ? Image.network(
                                      col.image,
                                      width: 40,
                                      height: 40,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => _avatarFallback(col.name),
                                    )
                                  : _avatarFallback(col.name),
                            ),
                            const SizedBox(height: 8),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              child: Text(
                                col.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: GoogleFonts.inter(
                                  color: AppTheme.textSecondary,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _avatarFallback(String name) {
    return CircleAvatar(
      radius: 20,
      backgroundColor: AppTheme.bgTertiary,
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : '?',
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
      ),
    );
  }

  // ── Error state ──
  Widget _buildError() {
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
              onPressed: _loadCollections,
              icon: const Icon(LucideIcons.refreshCw, size: 16),
              label: const Text('RETRY'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.neonCyan,
                foregroundColor: Colors.black,
                elevation: 0,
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

  // ── Empty state ──
  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: const [
          SizedBox(height: 60),
          Icon(LucideIcons.searchX, color: AppTheme.textTertiary, size: 48),
          SizedBox(height: 16),
          Text(
            'No NFTs found',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 16),
          ),
        ],
      ),
    );
  }

  // ── Single NFT card ──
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
            // Image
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
                  // Gradient overlay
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
            // Info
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

  Widget _imagePlaceholder() {
    return Container(
      color: AppTheme.bgTertiary,
      child: Center(
        child: Icon(LucideIcons.image, color: Colors.white.withOpacity(0.2), size: 32),
      ),
    );
  }
}
