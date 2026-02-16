import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:promptchain_mobile/models/opensea_nft_model.dart';
import 'package:promptchain_mobile/services/opensea_service.dart';
import 'package:promptchain_mobile/theme/app_theme.dart';
import 'package:url_launcher/url_launcher.dart';

/// Top collections – mirrors the web's TOP_COLLECTIONS list.
class _Collection {
  final String name;
  final String slug;
  final String image;
  const _Collection({required this.name, required this.slug, required this.image});
}

const List<_Collection> _topCollections = [
  _Collection(name: 'Bored Ape', slug: 'boredapeyachtclub', image: 'https://cloudflare-ipfs.com/ipfs/QmRRPWG96cmgTn2qSzjwr2qvfNEuhunv6FNeMFGa9bx6mQ'),
  _Collection(name: 'CryptoPunks', slug: 'cryptopunks', image: 'https://www.larvalabs.com/public/images/cryptopunks/punk8348.png'),
  _Collection(name: 'Azuki', slug: 'azuki', image: 'https://cloudflare-ipfs.com/ipfs/QmYDvPAXtiJg7s8JdRBSLWdgSphQdac8j1YuQNNxcGE1hg/0.png'),
  _Collection(name: 'Mutant Ape', slug: 'mutant-ape-yacht-club', image: 'https://cloudflare-ipfs.com/ipfs/QmWJW8yXhsVGfvvGLqhLuAqmPfhDxvyJkJUvkPNvUYPpHp'),
  _Collection(name: 'Doodles', slug: 'doodles-official', image: 'https://cloudflare-ipfs.com/ipfs/QmPMc4tcBsMqLRuCQtPmPe84bpSjrC3Ky7t3JWuHXYB4aS/1.png'),
  _Collection(name: 'Clone X', slug: 'clonex', image: 'https://cloudflare-ipfs.com/ipfs/QmXkxpwAHCtDXbbZHUwqtFucG1RMS6T87vi1CdvadfL7qA/1.png'),
  _Collection(name: 'Meebits', slug: 'meebits', image: 'https://cloudflare-ipfs.com/ipfs/QmWXJXRdExse2YHRY21Wvh4pjRxNRQcWVhcKw4DLVnqGqs/10000.png'),
  _Collection(name: 'Pudgy Penguins', slug: 'pudgypenguins', image: 'https://cloudflare-ipfs.com/ipfs/QmNf1UsmdGaMbpatQ6toXSkzDpizaGmC9zfunCyoz1enD5/penguin/1.png'),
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
    _fetchNFTs(reset: true);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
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
      backgroundColor: AppTheme.bgPrimary,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Explore NFTs',
          style: GoogleFonts.spaceGrotesk(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
      ),
      body: Column(
        children: [
          // ── Collection chips ──
          _buildCollectionSelector(),
          // ── NFT grid ──
          Expanded(child: _buildContent()),
        ],
      ),
    );
  }

  // ─── Collection horizontal scroll ───
  Widget _buildCollectionSelector() {
    return SizedBox(
      height: 100,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        itemCount: _topCollections.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final col = _topCollections[index];
          final isSelected = col.slug == _selectedSlug;
          return GestureDetector(
            onTap: () => _selectCollection(col.slug),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 80,
              decoration: BoxDecoration(
                color: isSelected
                    ? AppTheme.neonCyan.withOpacity(0.1)
                    : AppTheme.cardSurface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isSelected
                      ? AppTheme.neonCyan.withOpacity(0.5)
                      : AppTheme.glassBorder,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Image.network(
                      col.image,
                      width: 40,
                      height: 40,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => CircleAvatar(
                        radius: 20,
                        backgroundColor: AppTheme.bgTertiary,
                        child: Text(
                          col.name[0],
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    col.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      color: isSelected ? AppTheme.neonCyan : AppTheme.textSecondary,
                      fontSize: 10,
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
              const Icon(LucideIcons.alertCircle, color: Colors.red, size: 48),
              const SizedBox(height: 16),
              Text(_error!, textAlign: TextAlign.center, style: TextStyle(color: AppTheme.textSecondary)),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () => _fetchNFTs(reset: true),
                icon: const Icon(LucideIcons.refreshCw, size: 16),
                label: const Text('Retry'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.neonCyan,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_nfts.isEmpty) {
      return Center(
        child: Text('No NFTs found', style: TextStyle(color: AppTheme.textSecondary)),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _fetchNFTs(reset: true),
      color: AppTheme.neonCyan,
      backgroundColor: AppTheme.cardSurface,
      child: GridView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 0.72,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        // +1 for the "Load More" tile at the end
        itemCount: _nfts.length + (_nextCursor != null ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == _nfts.length) {
            return _buildLoadMoreTile();
          }
          return _buildNftCard(_nfts[index]);
        },
      ),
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
          color: AppTheme.cardSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.glassBorder),
        ),
        clipBehavior: Clip.antiAlias,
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
                        )
                      : _imagePlaceholder(),
                ],
              ),
            ),
            // ── Info ──
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Collection name (like web's nftCollection)
                  Text(
                    nft.collectionName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      color: AppTheme.neonCyan,
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 3),
                  // NFT name
                  Text(
                    nft.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.spaceGrotesk(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (nft.description.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      nft.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        color: AppTheme.textTertiary,
                        fontSize: 10,
                        height: 1.3,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Load-more tile at the bottom of grid ───
  Widget _buildLoadMoreTile() {
    return GestureDetector(
      onTap: _isLoadingMore ? null : () => _fetchNFTs(),
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.cardSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.glassBorder),
        ),
        child: Center(
          child: _isLoadingMore
              ? const CircularProgressIndicator(color: AppTheme.neonCyan, strokeWidth: 2)
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(LucideIcons.chevronDown, color: AppTheme.textSecondary, size: 28),
                    const SizedBox(height: 8),
                    Text(
                      'Load More',
                      style: GoogleFonts.inter(
                        color: AppTheme.textSecondary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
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
      child: const Center(
        child: Icon(LucideIcons.image, color: Colors.white24, size: 32),
      ),
    );
  }
}
