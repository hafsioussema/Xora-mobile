import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../../theme/app_theme.dart';
import '../../../../services/api_service.dart';
import '../../models/marketplace_models.dart';
import '../nft_detail_screen.dart';
import 'package:url_launcher/url_launcher.dart';

class LiveMarketTab extends StatefulWidget {
  const LiveMarketTab({Key? key}) : super(key: key);

  @override
  State<LiveMarketTab> createState() => _LiveMarketTabState();
}

class _LiveMarketTabState extends State<LiveMarketTab> {
  final ApiService _apiService = ApiService();
  final ScrollController _scrollController = ScrollController();
  
  List<LiveNFTListing> _listings = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _error;
  int _currentPage = 1;
  bool _hasMore = true;
  String _selectedChain = 'All';

  // Keys are what we send to the API (lowercase), labels are what we display
  final List<Map<String, String>> _chains = [
    {'key': 'All', 'label': 'ALL'},
    {'key': 'ethereum', 'label': 'ETHEREUM'},
    {'key': 'solana', 'label': 'SOLANA'},
    {'key': 'polygon', 'label': 'POLYGON'},
    {'key': 'hedera', 'label': 'HEDERA'},
  ];

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _fetchListings();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
      if (!_isLoadingMore && _hasMore) {
        _fetchMoreListings();
      }
    }
  }

  Future<void> _fetchListings() async {
    setState(() {
      _isLoading = true;
      _error = null;
      _currentPage = 1;
      _listings = [];
      _hasMore = true;
    });

    try {
      final response = await _apiService.getLiveListings(
        page: _currentPage,
        limit: 20,
        chain: _selectedChain,
      );

      if (!mounted) return;
      
      final List<dynamic> rawData = response['listings'] ?? [];
      final List<LiveNFTListing> parsed = rawData.map((e) => LiveNFTListing.fromJson(e)).toList();

      setState(() {
        _listings = parsed;
        _isLoading = false;
        _hasMore = parsed.length >= 20;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _fetchMoreListings() async {
    setState(() => _isLoadingMore = true);
    _currentPage++;

    try {
      final response = await _apiService.getLiveListings(
        page: _currentPage,
        limit: 20,
        chain: _selectedChain,
      );

      if (!mounted) return;

      final List<dynamic> rawData = response['listings'] ?? [];
      final List<LiveNFTListing> parsed = rawData.map((e) => LiveNFTListing.fromJson(e)).toList();

      setState(() {
        _listings.addAll(parsed);
        _isLoadingMore = false;
        _hasMore = parsed.isNotEmpty;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoadingMore = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildFiltersTab(),
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator(color: AppTheme.neonCyan))
              : _error != null
                  ? _buildError()
                  : _listings.isEmpty
                      ? _buildEmpty()
                      : RefreshIndicator(
                          onRefresh: _fetchListings,
                          color: AppTheme.neonCyan,
                          backgroundColor: AppTheme.bgSecondary,
                          child: GridView.builder(
                            controller: _scrollController,
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100), // padding bottom to clear app bar
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              childAspectRatio: 0.70,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                            ),
                            itemCount: _listings.length + (_isLoadingMore ? 2 : 0),
                            itemBuilder: (context, index) {
                              if (index >= _listings.length) {
                                return const Center(
                                  child: CircularProgressIndicator(color: AppTheme.neonCyan),
                                );
                              }
                              return _buildListingCard(_listings[index]);
                            },
                          ),
                        ),
        ),
      ],
    );
  }

  Widget _buildFiltersTab() {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: _chains.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final chain = _chains[index];
          final chainKey = chain['key']!;
          final chainLabel = chain['label']!;
          final isSelected = _selectedChain == chainKey;
          return GestureDetector(
            onTap: () {
              setState(() => _selectedChain = chainKey);
              _fetchListings();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? AppTheme.neonCyan.withOpacity(0.15) : AppTheme.glassBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected ? AppTheme.neonCyan : AppTheme.glassBorder,
                ),
              ),
              child: Center(
                child: Text(
                  chainLabel,
                  style: GoogleFonts.inter(
                    color: isSelected ? AppTheme.neonCyan : AppTheme.textSecondary,
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildListingCard(LiveNFTListing listing) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => NftDetailScreen(listing: listing)),
        );
      },
      child: Container(
      decoration: BoxDecoration(
        color: AppTheme.glassBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.glassBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Image filling top
          Positioned(
            top: 0, left: 0, right: 0, bottom: 80,
            child: listing.imageUrl.isNotEmpty
                ? Image.network(
                    listing.imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _imagePlaceholder(),
                  )
                : _imagePlaceholder(),
          ),
          
          // Gradient fading down
          Positioned(
            bottom: 80, left: 0, right: 0, height: 40,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, AppTheme.bgSecondary.withOpacity(0.9)],
                ),
              ),
            ),
          ),

          // Content section at bottom
          Positioned(
            bottom: 0, left: 0, right: 0, height: 80,
            child: Container(
              padding: const EdgeInsets.all(12),
              color: AppTheme.bgSecondary.withOpacity(0.9),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    listing.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.spaceGrotesk(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${listing.price} ${listing.currency}',
                        style: GoogleFonts.inter(
                          color: AppTheme.neonCyan,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppTheme.neonPurple.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: AppTheme.neonPurple.withOpacity(0.5)),
                        ),
                        child: Text(
                          listing.source.toUpperCase(),
                          style: GoogleFonts.jetBrainsMono(
                            color: AppTheme.neonPurple,
                            fontSize: 8,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Top left chain badge
          Positioned(
            top: 8, left: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.6),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white24, width: 0.5),
              ),
              child: Text(
                listing.blockchain,
                style: GoogleFonts.inter(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
              ),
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

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(LucideIcons.alertCircle, color: AppTheme.neonMagenta, size: 48),
            const SizedBox(height: 16),
            Text(
              'Failed to load market listings:\n$_error',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _fetchListings,
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.neonCyan),
              child: Text('RETRY', style: GoogleFonts.inter(color: Colors.black, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    // Find the display label for the current selected chain
    final label = _chains.firstWhere((c) => c['key'] == _selectedChain, orElse: () => {'label': _selectedChain})['label']!;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(LucideIcons.searchX, color: AppTheme.textTertiary, size: 48),
          const SizedBox(height: 16),
          Text(
            'No live listings found on $label.',
            style: GoogleFonts.inter(color: AppTheme.textSecondary, fontSize: 16),
          ),
        ],
      ),
    );
  }
}
