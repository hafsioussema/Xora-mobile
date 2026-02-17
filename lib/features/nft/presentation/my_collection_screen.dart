
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:promptchain_mobile/theme/app_theme.dart';
import 'package:promptchain_mobile/widgets/glass_card.dart';
import 'package:promptchain_mobile/widgets/animated_background.dart';

class MyCollectionScreen extends StatefulWidget {
  const MyCollectionScreen({super.key});

  @override
  State<MyCollectionScreen> createState() => _MyCollectionScreenState();
}

class _MyCollectionScreenState extends State<MyCollectionScreen> {
  String _selectedFilter = 'ALL';
  final TextEditingController _searchController = TextEditingController();

  final List<Map<String, String>> _nfts = [
    {
      'title': 'Cyberbot #001',
      'date': 'OCT 24, 2023',
      'status': 'MINTED',
      'image': 'assets/images/nft_mobile.png',
    },
    {
      'title': 'Neon Ghost',
      'date': 'OCT 23, 2023',
      'status': 'DRAFT',
      'image': 'assets/images/nft_mobile2.png',
    },
    {
      'title': 'Rust Knight',
      'date': 'OCT 22, 2023',
      'status': 'MINTED',
      'image': 'assets/images/nft_mobile.png',
    },
    {
      'title': 'Void Walker',
      'date': 'OCT 20, 2023',
      'status': 'MINTED',
      'image': 'assets/images/nft_mobile2.png',
    },
    {
      'title': 'Circuit King',
      'date': 'OCT 19, 2023',
      'status': 'DRAFT',
      'image': 'assets/images/nft_mobile.png',
    },
    {
      'title': 'Mecha Soul',
      'date': 'OCT 18, 2023',
      'status': 'MINTED',
      'image': 'assets/images/nft_mobile2.png',
    },
  ];

  List<Map<String, String>> get _filteredNfts {
    var filtered = _nfts;
    
    // Apply Status Filter
    if (_selectedFilter != 'ALL') {
      filtered = filtered.where((nft) => nft['status'] == _selectedFilter).toList();
    }

    // Apply Search Filter
    final searchText = _searchController.text.toLowerCase();
    if (searchText.isNotEmpty) {
      filtered = filtered.where((nft) => 
        nft['title']!.toLowerCase().contains(searchText)
      ).toList();
    }

    return filtered;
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
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            margin: const EdgeInsets.only(right: 16),
            decoration: BoxDecoration(
              color: AppTheme.cardSurface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.glassBorder),
            ),
            child: Text(
              '${_nfts.length} NFTs',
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
          Column(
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
                      border: InputBorder.none,
                    ),
                  ),
                ),
              ),

          // Filters
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _buildFilterTab('ALL'),
                const SizedBox(width: 12),
                _buildFilterTab('DRAFTS', filterValue: 'DRAFT'),
                const SizedBox(width: 12),
                _buildFilterTab('MINTED'),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // NFT Grid
          Expanded(
            child: GridView.builder(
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
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {}, // Navigate to create?
        backgroundColor: AppTheme.cardSurface,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
            side: const BorderSide(color: AppTheme.glassBorder, width: 1)
        ),
        child: const Icon(LucideIcons.plus, color: AppTheme.neonCyan),
      ),
    );
  }

  Widget _buildFilterTab(String label, {String? filterValue}) {
    final value = filterValue ?? label;
    final isSelected = _selectedFilter == value;
    return GestureDetector(
      onTap: () => setState(() => _selectedFilter = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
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

  Widget _buildNftCard(Map<String, String> nft) {
    return Container(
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
                Image.asset(
                  nft['image']!,
                  fit: BoxFit.cover,
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.6),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: Colors.white.withOpacity(0.1)),
                    ),
                    child: Text(
                      nft['status']!,
                      style: GoogleFonts.jetBrainsMono(
                        color: nft['status'] == 'MINTED' ? AppTheme.neonCyan : AppTheme.textSecondary,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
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
                  nft['title']!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.spaceGrotesk(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  nft['date']!,
                  style: GoogleFonts.inter(
                    color: AppTheme.textTertiary,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
