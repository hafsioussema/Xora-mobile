import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../../theme/app_theme.dart';
import '../../../../services/api_service.dart';
import '../../models/marketplace_models.dart';

class PlatformMarketTab extends StatefulWidget {
  const PlatformMarketTab({Key? key}) : super(key: key);

  @override
  State<PlatformMarketTab> createState() => _PlatformMarketTabState();
}

class _PlatformMarketTabState extends State<PlatformMarketTab> {
  final ApiService _apiService = ApiService();
  final ScrollController _scrollController = ScrollController();
  
  List<MarketplaceListing> _listings = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _error;
  int _currentPage = 1;
  bool _hasMore = true;
  String _selectedSort = 'newest';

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
      final response = await _apiService.getPlatformListings(
        page: _currentPage,
        limit: 20,
        sortBy: _selectedSort,
      );

      if (!mounted) return;
      
      final List<dynamic> rawData = response['listings'] ?? [];
      final List<MarketplaceListing> parsed = rawData.map((e) => MarketplaceListing.fromJson(e)).toList();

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
      final response = await _apiService.getPlatformListings(
        page: _currentPage,
        limit: 20,
        sortBy: _selectedSort,
      );

      if (!mounted) return;

      final List<dynamic> rawData = response['listings'] ?? [];
      final List<MarketplaceListing> parsed = rawData.map((e) => MarketplaceListing.fromJson(e)).toList();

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
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              childAspectRatio: 0.65, // Taller to fit buy button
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
    final sorts = [
      {'id': 'newest', 'label': 'Newest'},
      {'id': 'price_low', 'label': 'Price: Low-High'},
      {'id': 'price_high', 'label': 'Price: High-Low'},
    ];

    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: sorts.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final sort = sorts[index];
          final isSelected = _selectedSort == sort['id'];
          return GestureDetector(
            onTap: () {
              setState(() => _selectedSort = sort['id']!);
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
                child: Row(
                  children: [
                    if (isSelected) const Icon(LucideIcons.check, size: 14, color: AppTheme.neonCyan),
                    if (isSelected) const SizedBox(width: 4),
                    Text(
                      sort['label']!,
                      style: GoogleFonts.inter(
                        color: isSelected ? AppTheme.neonCyan : AppTheme.textSecondary,
                        fontSize: 12,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildListingCard(MarketplaceListing listing) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.glassBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.glassBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Image filling top half
          Expanded(
            flex: 3,
            child: Stack(
              fit: StackFit.expand,
              children: [
                listing.imageUrl.isNotEmpty
                    ? Image.network(
                        listing.imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _imagePlaceholder(),
                      )
                    : _imagePlaceholder(),
                
                // Active badge
                Positioned(
                  top: 8, left: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.neonGreen.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.neonGreen.withOpacity(0.5)),
                    ),
                    child: Text(
                      'ACTIVE',
                      style: GoogleFonts.jetBrainsMono(color: AppTheme.neonGreen, fontSize: 8, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          // Content section at bottom half
          Expanded(
            flex: 2,
            child: Container(
              padding: const EdgeInsets.all(12),
              color: AppTheme.bgSecondary.withOpacity(0.9),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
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
                      Text(
                        '${listing.price} ${listing.currency}',
                        style: GoogleFonts.inter(
                          color: AppTheme.neonCyan,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  
                  // Buy Button
                  SizedBox(
                    width: double.infinity,
                    height: 32,
                    child: ElevatedButton(
                      onPressed: () {
                        // Implement buy logic or navigate to details
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.neonCyan,
                        foregroundColor: Colors.black,
                        padding: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: Text(
                        'BUY NOW',
                        style: GoogleFonts.spaceGrotesk(fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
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
              'Failed to load platform listings:\n$_error',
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
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(LucideIcons.inbox, color: AppTheme.textTertiary, size: 48),
          const SizedBox(height: 16),
          Text(
            'No platform listings available.',
            style: GoogleFonts.inter(color: AppTheme.textSecondary, fontSize: 16),
          ),
        ],
      ),
    );
  }
}
