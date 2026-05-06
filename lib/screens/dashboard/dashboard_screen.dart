/// Écran de dashboard principal

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../widgets/link_wallet_button.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/animated_background.dart';
import '../../widgets/pct_balance_badge.dart';
import '../../widgets/buy_coins_sheet.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../features/workflows/screens/workflows_screen.dart';
import '../../features/nft/presentation/nft_generation_screen.dart';
import '../../features/nft/presentation/my_collection_screen.dart';
import '../../features/trading_assistant/screens/trading_assistant_screen.dart';
import '../../features/marketplace/presentation/marketplace_screen.dart';
import '../../screens/explore/explore_screen.dart';
import '../../screens/events/events_screen.dart';
import '../../features/teachable/presentation/teachable_screen.dart';
import '../../screens/audit/security_audit_screen.dart';
import '../../screens/migration/cross_chain_migration_screen.dart';
import '../../screens/chat/chat_screen.dart';

class DashboardScreen extends StatefulWidget {
  final VoidCallback onLogout;

  const DashboardScreen({
    Key? key,
    required this.onLogout,
  }) : super(key: key);

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String? _activeCategory;
  final TextEditingController _searchController = TextEditingController();
  int _pctBalance = 0;
  final _api = ApiService();

  @override
  void initState() {
    super.initState();
    _loadBalance();
  }

  Future<void> _loadBalance() async {
    try {
      final balance = await _api.getMyPctBalance();
      if (mounted) setState(() => _pctBalance = balance);
    } catch (e) {
      debugPrint('Failed to load PCTT balance: $e');
      if (mounted) setState(() => _pctBalance = 0);
    }
  }

  void _handlePurchaseComplete(int creditedAmount) {
    if (mounted) {
      setState(() {
        _pctBalance += creditedAmount;
      });
    }
    // Delay background load to eventually sync with mirror node after it indexes
    Future.delayed(const Duration(seconds: 10), () {
      if (mounted) _loadBalance();
    });
  }

  final List<Map<String, dynamic>> _allActions = [
    // AI HUB
    {'title': 'My Workflows', 'desc': 'Manage your AI automations', 'icon': Icons.account_tree, 'color': AppTheme.neonCyan, 'category': 'AI HUB', 'status': 'live'},
    {'title': 'Smart Generator', 'desc': 'Generate secure contracts with AI', 'icon': Icons.description, 'color': AppTheme.neonCyan, 'category': 'AI HUB', 'status': 'live'},
    {'title': 'Contract History', 'desc': 'Browse & manage generated contracts', 'icon': Icons.history, 'color': AppTheme.neonPurple, 'category': 'AI HUB', 'status': 'live'},
    {'title': 'Trading Assistant', 'desc': 'AI-powered signals & bots', 'icon': Icons.trending_up, 'color': AppTheme.neonPurple, 'category': 'AI HUB', 'status': 'live'},
    {'title': 'NFT Generator', 'desc': 'Create unique NFT artwork', 'icon': Icons.palette, 'color': AppTheme.neonMagenta, 'category': 'AI HUB', 'status': 'beta'},
    {'title': 'My Collection', 'desc': 'Manage your NFT gallery', 'icon': Icons.collections, 'color': AppTheme.neonCyan, 'category': 'AI HUB', 'status': 'live'},
    {'title': 'Marketplace', 'desc': 'Buy & Sell NFTs', 'icon': Icons.storefront, 'color': AppTheme.neonMagenta, 'category': 'AI HUB', 'status': 'new'},
    {'title': 'NFT Explorer', 'desc': 'Browse OpenSea Marketplace', 'icon': Icons.explore, 'color': AppTheme.neonPurple, 'category': 'AI HUB', 'status': 'new'},
    {'title': 'Events', 'desc': 'NFT campaigns & rewards', 'icon': Icons.event, 'color': AppTheme.neonOrange, 'category': 'AI HUB', 'status': 'new'},
    {'title': 'Teachable AI', 'desc': 'Train custom AI models on-device', 'icon': Icons.psychology_alt, 'color': AppTheme.neonCyan, 'category': 'AI HUB', 'status': 'new'},
    {'title': 'AI News Bot', 'desc': 'Real-time blockchain summaries', 'icon': Icons.newspaper, 'color': AppTheme.neonOrange, 'category': 'AI HUB', 'status': 'live'},
    {'title': 'Web3 Chatbot', 'desc': 'Your personal crypto expert', 'icon': Icons.chat_bubble_outline, 'color': AppTheme.neonCyan, 'category': 'AI HUB', 'status': 'live'},
    {'title': 'Security Auditor', 'desc': 'Automated code auditing', 'icon': Icons.security, 'color': AppTheme.neonGreen, 'category': 'AI HUB', 'status': 'live'},
    
    // DEV TOOLS
    {'title': 'Cross-Chain Migration', 'desc': 'Migrate contracts across 16+ chains', 'icon': Icons.swap_horiz, 'color': AppTheme.neonPurple, 'category': 'DEV TOOLS', 'status': 'live'},
    {'title': 'API/SDK Access', 'desc': 'REST & WebSocket APIs', 'icon': Icons.code, 'color': AppTheme.neonCyan, 'category': 'DEV TOOLS', 'status': 'live'},
    {'title': 'LLM Deployment', 'desc': 'Deploy AI models on-chain', 'icon': Icons.psychology, 'color': AppTheme.neonPurple, 'category': 'DEV TOOLS', 'status': 'beta'},
    {'title': 'Multi-Chain', 'desc': 'Deploy across 5+ blockchains', 'icon': Icons.layers, 'color': AppTheme.neonGreen, 'category': 'DEV TOOLS', 'status': 'live'},
    
    // INFRA
    {'title': 'GPU Marketplace', 'desc': 'Rent GPU compute power', 'icon': Icons.storage, 'color': AppTheme.neonOrange, 'category': 'INFRA', 'status': 'beta'},
    {'title': 'AI Infrastructure', 'desc': 'Deploy autonomous AI agents', 'icon': Icons.smart_toy, 'color': AppTheme.neonCyan, 'category': 'INFRA', 'status': 'live'},
    {'title': 'Decentralized ML', 'desc': 'Distributed compute network', 'icon': Icons.public, 'color': AppTheme.neonPurple, 'category': 'INFRA', 'status': 'soon'},
    
    // ENTERPRISE
    {'title': 'Launchpad', 'desc': 'Launch your token with ease', 'icon': Icons.rocket_launch, 'color': AppTheme.neonCyan, 'category': 'ENTERPRISE', 'status': 'live'},
    {'title': 'Staking Port', 'desc': 'Custom staking infrastructure', 'icon': Icons.monetization_on, 'color': AppTheme.neonPurple, 'category': 'ENTERPRISE', 'status': 'live'},
    {'title': 'Whitelabel', 'desc': 'Your brand, our technology', 'icon': Icons.branding_watermark, 'color': AppTheme.neonMagenta, 'category': 'ENTERPRISE', 'status': 'live'},
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthViewModel>(
      builder: (context, authVM, _) {
        final user = authVM.user;
        final filteredActions = _allActions.where((action) {
          final matchesCategory = _activeCategory == null || action['category'] == _activeCategory;
          final matchesSearch = action['title'].toString().toLowerCase().contains(_searchController.text.toLowerCase());
          return matchesCategory && matchesSearch;
        }).toList();

        return Scaffold(
          backgroundColor: AppTheme.bgPrimary,
          body: Stack(
            children: [
              const Positioned.fill(child: AnimatedBackground()),
              SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 20),
                      _buildHeader(context, authVM),
                      const SizedBox(height: 24),

                      // Welcome & Stats
                      _buildStatsRow(),
                      const SizedBox(height: 32),

                      // Wallet Link Card
                      GlassCard(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.account_balance_wallet, color: AppTheme.neonCyan, size: 24),
                                SizedBox(width: 12),
                                Text(
                                  'Web3 Connection',
                                  style: TextStyle(
                                    color: AppTheme.textPrimary,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            LinkWalletButton(onSuccess: _loadBalance),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),

                      // Search & Filters
                      _buildSearchAndFilters(),
                      const SizedBox(height: 24),

                      // Grid Header
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _activeCategory?.toUpperCase() ?? 'ALL SOLUTIONS',
                            style: GoogleFonts.jetBrainsMono(
                              color: AppTheme.textTertiary,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 2,
                            ),
                          ),
                          Text(
                            '${filteredActions.length} ITEMS',
                            style: GoogleFonts.jetBrainsMono(
                              color: AppTheme.neonCyan.withOpacity(0.5),
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _buildActionGrid(filteredActions),

                      const SizedBox(height: 32),
                      _buildProfileCard(user),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatsRow() {
    final stats = [
      {'label': 'AI AGENTS', 'value': '13', 'color': AppTheme.neonCyan},
      {'label': 'PCTT BALANCE', 'value': _pctBalance.toString(), 'color': AppTheme.neonGreen},
      {'label': 'CHAINS', 'value': '5+', 'color': AppTheme.neonPurple},
    ];

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: stats.map((stat) => Expanded(
        child: Container(
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          decoration: BoxDecoration(
            color: (stat['color'] as Color).withOpacity(0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: (stat['color'] as Color).withOpacity(0.1)),
          ),
          child: Column(
            children: [
              Text(
                stat['value'] as String,
                style: GoogleFonts.spaceGrotesk(
                  color: stat['color'] as Color,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                stat['label'] as String,
                style: GoogleFonts.jetBrainsMono(
                  color: AppTheme.textTertiary,
                  fontSize: 8,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      )).toList(),
    );
  }

  Widget _buildSearchAndFilters() {
    final categories = ['AI HUB', 'DEV TOOLS', 'INFRA', 'ENTERPRISE'];
    
    return Column(
      children: [
        // Search
        Container(
          height: 48,
          decoration: BoxDecoration(
            color: AppTheme.cardSurface.withOpacity(0.5),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.glassBorder),
          ),
          child: TextField(
            controller: _searchController,
            onChanged: (v) => setState(() {}),
            style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Search solutions...',
              hintStyle: TextStyle(color: AppTheme.textTertiary.withOpacity(0.5)),
              prefixIcon: const Icon(Icons.search, color: AppTheme.textTertiary, size: 20),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
        const SizedBox(height: 16),
        // Filter Chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _buildFilterChip(null, 'All'),
              ...categories.map((cat) => _buildFilterChip(cat, cat)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFilterChip(String? category, String label) {
    bool isActive = _activeCategory == category;
    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: GestureDetector(
        onTap: () => setState(() => _activeCategory = category),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: isActive ? AppTheme.neonCyan.withOpacity(0.1) : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isActive ? AppTheme.neonCyan : AppTheme.glassBorder,
              width: 1,
            ),
          ),
          child: Text(
            label,
            style: GoogleFonts.inter(
              color: isActive ? AppTheme.neonCyan : AppTheme.textSecondary,
              fontSize: 12,
              fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, AuthViewModel authVM) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'WELCOME BACK,',
                style: GoogleFonts.jetBrainsMono(
                  color: AppTheme.textTertiary,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              ShaderMask(
                shaderCallback: (bounds) => AppTheme.primaryGradient.createShader(
                  Rect.fromLTWH(0, 0, bounds.width, bounds.height),
                ),
                child: Text(
                  authVM.user?.firstName.toUpperCase() ?? 'GUEST',
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.spaceGrotesk(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
        Row(
          children: [
            PctBalanceBadge(
              balance: _pctBalance,
              onTap: () => BuyCoinsSheet.show(
                context,
                currentBalance: _pctBalance,
                onPurchaseComplete: _handlePurchaseComplete,
              ),
            ),
            const SizedBox(width: 8),
            _buildNotificationBell(),
            const SizedBox(width: 8),
            _buildUserAvatar(authVM.user?.firstName ?? 'U'),
            const SizedBox(width: 12),
            _buildLogoutButton(context, authVM),
          ],
        ),
      ],
    );
  }

  Widget _buildNotificationBell() {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AppTheme.cardSurface.withOpacity(0.5),
        shape: BoxShape.circle,
        border: Border.all(color: AppTheme.glassBorder),
      ),
      child: Stack(
        children: [
          const Icon(Icons.notifications_none, color: AppTheme.textSecondary, size: 20),
          Positioned(
            right: 0,
            top: 0,
            child: Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(color: AppTheme.neonCyan, shape: BoxShape.circle),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserAvatar(String name) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        gradient: AppTheme.primaryGradient,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppTheme.neonCyan.withOpacity(0.2),
            blurRadius: 10,
          ),
        ],
      ),
      child: Center(
        child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : 'U',
          style: GoogleFonts.spaceGrotesk(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ),
    );
  }

  Widget _buildLogoutButton(BuildContext context, AuthViewModel authVM) {
    return IconButton(
      onPressed: () => _confirmLogout(context, authVM),
      icon: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppTheme.neonMagenta.withOpacity(0.1),
          shape: BoxShape.circle,
          border: Border.all(color: AppTheme.neonMagenta.withOpacity(0.2)),
        ),
        child: const Icon(Icons.logout, color: AppTheme.neonMagenta, size: 20),
      ),
    );
  }

  void _confirmLogout(BuildContext context, AuthViewModel authVM) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.cardSurface,
        title: Text('Logout', style: GoogleFonts.spaceGrotesk(color: AppTheme.textPrimary)),
        content: Text('Are you sure you want to disconnect?', style: GoogleFonts.inter(color: AppTheme.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: GoogleFonts.inter(color: AppTheme.textSecondary)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              widget.onLogout();
            },
            child: Text('Logout', style: GoogleFonts.inter(color: AppTheme.neonMagenta, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildActionGrid(List<Map<String, dynamic>> actions) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        childAspectRatio: 0.85,
      ),
      itemCount: actions.length,
      itemBuilder: (context, index) {
        final action = actions[index];
        return GestureDetector(
          onTap: () {
            if (action['title'] == 'Smart Generator') {
              Navigator.pushNamed(context, '/smart-contract');
            } else if (action['title'] == 'Contract History') {
              Navigator.pushNamed(context, '/history');
            } else if (action['title'] == 'My Workflows') {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const WorkflowsScreen()),
              );
            } else if (action['title'] == 'NFT Generator') {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const NftGenerationScreen()),
              );
            } else if (action['title'] == 'My Collection') {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const MyCollectionScreen()),
              );
            } else if (action['title'] == 'Trading Assistant') {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const TradingAssistantScreen()),
              );
            } else if (action['title'] == 'NFT Explorer') {
               Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ExploreScreen()),
              );
            } else if (action['title'] == 'Marketplace') {
               Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const MarketplaceScreen()),
              );
            } else if (action['title'] == 'Events') {
               Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const EventsScreen()),
              );
            } else if (action['title'] == 'Teachable AI') {
               Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const TeachableScreen()),
              );
            } else if (action['title'] == 'Security Auditor') {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SecurityAuditScreen()),
              );
            } else if (action['title'] == 'Web3 Chatbot') {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ChatScreen()),
              );
            } else if (action['title'] == 'Cross-Chain Migration') {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const CrossChainMigrationScreen()),
              );
            }
          },
          child: GlassCard(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Icon(action['icon'] as IconData, color: action['color'] as Color, size: 24),
                    _buildStatusBadge(action['status'] as String),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  action['title'] as String,
                  style: GoogleFonts.inter(
                    color: AppTheme.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Expanded(
                  child: Text(
                    action['desc'] as String,
                    style: GoogleFonts.inter(
                      color: AppTheme.textSecondary,
                      fontSize: 10,
                    ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text(
                      action['status'] == 'soon' ? 'COMING SOON' : 'LAUNCH',
                      style: GoogleFonts.jetBrainsMono(
                        color: action['color'] as Color,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    Icon(Icons.arrow_forward, color: action['color'] as Color, size: 12),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatusBadge(String status) {
    Color color;
    String text;
    switch (status) {
      case 'live':
        color = AppTheme.neonGreen;
        text = 'LIVE';
        break;
      case 'beta':
        color = AppTheme.neonOrange;
        text = 'BETA';
        break;
      default:
        color = AppTheme.textTertiary;
        text = 'SOON';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withOpacity(0.3), width: 0.5),
      ),
      child: Text(
        text,
        style: GoogleFonts.jetBrainsMono(color: color, fontSize: 7, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildProfileCard(dynamic user) {
    return GlassCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ACCOUNT PROFILE',
            style: GoogleFonts.jetBrainsMono(
              color: AppTheme.textTertiary,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          _buildInfoRow('Full Name', user?.fullName ?? 'Anonymous'),
          const Divider(color: AppTheme.glassBorder, height: 24),
          _buildInfoRow('Email Address', user?.email ?? 'Not provided'),
          const Divider(color: AppTheme.glassBorder, height: 24),
          _buildInfoRow('Protocol Role', (user?.role ?? 'User').toUpperCase()),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: GoogleFonts.jetBrainsMono(color: AppTheme.textTertiary, fontSize: 10),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: GoogleFonts.inter(color: AppTheme.textPrimary, fontSize: 15, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }
}
