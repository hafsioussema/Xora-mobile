
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:promptchain_mobile/theme/app_theme.dart';
import 'package:promptchain_mobile/widgets/animated_background.dart';
import 'package:promptchain_mobile/widgets/link_wallet_button.dart';
import 'package:promptchain_mobile/services/api_service.dart';
import 'package:promptchain_mobile/models/nft_model.dart';
import 'nft_detail_screen.dart';

class MyCollectionScreen extends StatefulWidget {
  const MyCollectionScreen({super.key});

  @override
  State<MyCollectionScreen> createState() => _MyCollectionScreenState();
}

class _MyCollectionScreenState extends State<MyCollectionScreen> {
  String _selectedFilter = 'ALL';
  final TextEditingController _searchController = TextEditingController();
  final ApiService _apiService = ApiService();
  
  List<GeneratedNFT> _nfts = [];
  bool _isLoading = true;
  String? _error;
  int _userCredits = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    
    try {
      final results = await Future.wait([
        _apiService.getUserNFTs(),
        _apiService.getCurrentUser(),
      ]);
      
      final nftData = results[0] as List<dynamic>;
      final userData = results[1] as Map<String, dynamic>;
      
      setState(() {
        _nfts = nftData.map((json) => GeneratedNFT.fromJson(json as Map<String, dynamic>)).toList();
        _userCredits = userData['credits'] as int? ?? 0;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  List<GeneratedNFT> get _filteredNfts {
    var filtered = _nfts;
    
    // Apply Status Filter
    if (_selectedFilter != 'ALL') {
      if (_selectedFilter == 'DRAFT') {
        filtered = filtered.where((nft) => !nft.isMinted).toList();
      } else if (_selectedFilter == 'MINTED') {
        filtered = filtered.where((nft) => nft.isMinted).toList();
      } else if (_selectedFilter == 'HEDERA') {
        filtered = filtered.where((nft) => nft.isDeployed).toList();
      } else if (_selectedFilter == 'EVM') {
        filtered = filtered.where((nft) => nft.web3Minted).toList();
      } else if (_selectedFilter == 'SOLANA') {
        filtered = filtered.where((nft) => nft.solanaMinted).toList();
      }
    }

    // Apply Search Filter
    final searchText = _searchController.text.toLowerCase();
    if (searchText.isNotEmpty) {
      filtered = filtered.where((nft) => 
        nft.prompt.toLowerCase().contains(searchText) ||
        (nft.metadata?.name?.toLowerCase().contains(searchText) ?? false) ||
        nft.modelId.toLowerCase().contains(searchText)
      ).toList();
    }

    return filtered;
  }

  Map<String, int> get _stats {
    return {
      'total': _nfts.length,
      'minted': _nfts.where((nft) => nft.isMinted).length,
      'hedera': _nfts.where((nft) => nft.isDeployed).length,
      'evm': _nfts.where((nft) => nft.web3Minted).length,
      'solana': _nfts.where((nft) => nft.solanaMinted).length,
      'drafts': _nfts.where((nft) => !nft.isMinted).length,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'My Collection',
          style: GoogleFonts.spaceGrotesk(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        actions: [
          // PCTT Balance Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              color: AppTheme.cardSurface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.glassBorder),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppTheme.neonGreen,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '$_userCredits PCTT',
                  style: GoogleFonts.jetBrainsMono(
                    color: AppTheme.neonGreen,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          // NFT Count Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            margin: const EdgeInsets.only(right: 16),
            decoration: BoxDecoration(
              color: AppTheme.cardSurface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.glassBorder),
            ),
            child: Text(
              '${_filteredNfts.length} NFTs',
              style: GoogleFonts.jetBrainsMono(
                color: AppTheme.neonCyan,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          const AnimatedBackground(),
          RefreshIndicator(
            onRefresh: _loadData,
            color: AppTheme.neonCyan,
            backgroundColor: AppTheme.cardSurface,
            child: Column(
              children: [
              // Search Bar
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: AppTheme.cardSurface.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.glassBorder),
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (_) => setState(() {}),
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      icon: const Icon(LucideIcons.search, color: AppTheme.textSecondary, size: 20),
                      hintText: 'Search collection...',
                      hintStyle: TextStyle(color: AppTheme.textTertiary),
                      suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(LucideIcons.x, color: AppTheme.textSecondary, size: 18),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {});
                                },
                              )
                            : null,
                    ),
                  ),
                ),
              ),

              // Stats Row
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    _buildStatCard('Total', _stats['total'] ?? 0, AppTheme.neonCyan),
                    const SizedBox(width: 8),
                    _buildStatCard('Minted', _stats['minted'] ?? 0, AppTheme.neonGreen),
                    const SizedBox(width: 8),
                    _buildStatCard('Drafts', _stats['drafts'] ?? 0, AppTheme.textSecondary),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Wallet Connection
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.cardSurface.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.glassBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'WEB3 CONNECTION',
                        style: GoogleFonts.jetBrainsMono(
                          color: AppTheme.textTertiary,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.5,
                        ),
                      ),
                      const SizedBox(height: 12),
                      LinkWalletButton(onSuccess: _loadData),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Filters
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    _buildFilterTab('ALL'),
                    const SizedBox(width: 8),
                    _buildFilterTab('DRAFTS', filterValue: 'DRAFT'),
                    const SizedBox(width: 8),
                    _buildFilterTab('MINTED'),
                    const SizedBox(width: 8),
                    _buildFilterTab('HEDERA'),
                    const SizedBox(width: 8),
                    _buildFilterTab('EVM'),
                    const SizedBox(width: 8),
                    _buildFilterTab('SOLANA'),
                  ],
                ),
              ),
              const SizedBox(height: 16),

          // NFT Grid
          Expanded(
            child: _isLoading
                      ? const Center(
                          child: CircularProgressIndicator(
                            color: AppTheme.neonCyan,
                          ),
                        )
                      : _error != null
                          ? _buildErrorState()
                          : _filteredNfts.isEmpty
                              ? _buildEmptyState()
                              : GridView.builder(
                                  padding: const EdgeInsets.all(16),
                                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    childAspectRatio: 0.75,
                                    crossAxisSpacing: 16,
                                    mainAxisSpacing: 16,
                                  ),
                                  itemCount: _filteredNfts.length,
                                  itemBuilder: (context, index) {
                                    final nft = _filteredNfts[index];
                                    return _buildNftCard(nft);
                                  },
                                ),
          ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // Navigate to NFT generation screen
          Navigator.pushNamed(context, '/nft-generate');
        },
        backgroundColor: AppTheme.neonCyan,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(30),
        ),
        child: const Icon(LucideIcons.plus, color: Colors.black),
      ),
    );
  }

  Widget _buildStatCard(String label, int value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: AppTheme.cardSurface.withOpacity(0.5),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Text(
              value.toString(),
              style: GoogleFonts.spaceGrotesk(
                color: color,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              label,
              style: GoogleFonts.inter(
                color: AppTheme.textTertiary,
                fontSize: 10,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            LucideIcons.alertCircle,
            size: 48,
            color: Colors.redAccent.withOpacity(0.8),
          ),
          const SizedBox(height: 16),
          Text(
            'Failed to load collection',
            style: GoogleFonts.spaceGrotesk(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _error ?? 'Unknown error',
            style: GoogleFonts.inter(
              color: AppTheme.textSecondary,
              fontSize: 14,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _loadData,
            icon: const Icon(LucideIcons.refreshCw, size: 16),
            label: const Text('Retry'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.neonCyan,
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppTheme.cardSurface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.glassBorder),
            ),
            child: Icon(
              LucideIcons.image,
              size: 40,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'No NFTs Found',
            style: GoogleFonts.spaceGrotesk(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _searchController.text.isNotEmpty
                ? "We couldn't find any NFTs matching your search."
                : "Your collection is empty. Create your first AI-generated NFT!",
            style: GoogleFonts.inter(
              color: AppTheme.textSecondary,
              fontSize: 14,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          if (_searchController.text.isEmpty)
            ElevatedButton.icon(
              onPressed: () => Navigator.pushNamed(context, '/nft-generate'),
              icon: const Icon(LucideIcons.plus, size: 16),
              label: const Text('Create NFT'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.neonCyan,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFilterTab(String label, {String? filterValue}) {
    final value = filterValue ?? label;
    final isSelected = _selectedFilter == value;
    return GestureDetector(
      onTap: () => setState(() => _selectedFilter = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.neonCyan : AppTheme.cardSurface.withOpacity(0.5),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppTheme.neonCyan : AppTheme.glassBorder,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            color: isSelected ? Colors.black : AppTheme.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildNftCard(GeneratedNFT nft) {
    return GestureDetector(
      onTap: () async {
        final result = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => NFTDetailScreen(nft: nft),
          ),
        );
        if (result == true) {
          // Refresh data if NFT was updated
          _loadData();
        }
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
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.network(
                    nft.imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      color: AppTheme.cardSurface,
                      child: Icon(
                        LucideIcons.image,
                        color: AppTheme.textSecondary,
                        size: 32,
                      ),
                    ),
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Container(
                        color: AppTheme.cardSurface,
                        child: Center(
                          child: CircularProgressIndicator(
                            color: AppTheme.neonCyan,
                            value: loadingProgress.expectedTotalBytes != null
                                ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                                : null,
                          ),
                        ),
                      );
                    },
                  ),
                  // Gradient overlay
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: Container(
                      height: 60,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withOpacity(0.8),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // Multi-chain status badges
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        if (nft.isDeployed)
                          _buildChainBadge('HEDERA', AppTheme.neonGreen),
                        if (nft.web3Minted)
                          _buildChainBadge('EVM', Colors.blue),
                        if (nft.solanaMinted)
                          _buildChainBadge('SOLANA', AppTheme.neonPurple),
                        if (!nft.isMinted)
                          _buildChainBadge('DRAFT', AppTheme.textSecondary),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nft.metadata?.name ?? (nft.prompt.length > 20 ? '${nft.prompt.substring(0, 20)}...' : nft.prompt),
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
                    _formatDate(nft.createdAt),
                    style: GoogleFonts.inter(
                      color: AppTheme.textTertiary,
                      fontSize: 10,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: nft.isMinted ? AppTheme.neonGreen : AppTheme.textSecondary,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        nft.isMinted ? 'Minted' : 'Draft',
                        style: GoogleFonts.inter(
                          color: nft.isMinted ? AppTheme.neonGreen : AppTheme.textSecondary,
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChainBadge(String label, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.7),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 4,
            height: 4,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.5),
                  blurRadius: 4,
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: GoogleFonts.jetBrainsMono(
              color: color,
              fontSize: 8,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final months = ['JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }
}
