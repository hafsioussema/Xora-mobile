import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:promptchain_mobile/theme/app_theme.dart';
import 'package:promptchain_mobile/services/api_service.dart';
import 'package:promptchain_mobile/models/contract_history_model.dart';
import 'package:promptchain_mobile/widgets/animated_background.dart';

class ContractHistoryScreen extends StatefulWidget {
  const ContractHistoryScreen({super.key});

  @override
  State<ContractHistoryScreen> createState() => _ContractHistoryScreenState();
}

class _ContractHistoryScreenState extends State<ContractHistoryScreen> {
  final ApiService _apiService = ApiService();
  final TextEditingController _searchController = TextEditingController();

  List<ContractHistory> _contracts = [];
  ContractStats? _stats;
  bool _loading = true;
  int _total = 0;
  int _page = 0;
  String? _statusFilter;
  ContractHistory? _selectedContract;
  static const int _pageSize = 10;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    await Future.wait([_loadContracts(), _loadStats()]);
  }

  Future<void> _loadContracts() async {
    setState(() => _loading = true);
    try {
      if (_searchController.text.isNotEmpty) {
        final results = await _apiService.searchContracts(
          _searchController.text,
          status: _statusFilter,
        );
        setState(() {
          _contracts = results
              .map((json) => ContractHistory.fromJson(json as Map<String, dynamic>))
              .toList();
          _total = _contracts.length;
          _loading = false;
        });
      } else {
        final data = await _apiService.getContracts(
          limit: _pageSize,
          skip: _page * _pageSize,
        );
        final contractsList = (data['contracts'] as List<dynamic>?) ?? [];
        setState(() {
          _contracts = contractsList
              .map((json) => ContractHistory.fromJson(json as Map<String, dynamic>))
              .where((c) => _statusFilter == null || c.status == _statusFilter)
              .toList();
          _total = (data['total'] as int?) ?? 0;
          _loading = false;
        });
      }
    } catch (e) {
      setState(() => _loading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load contracts: $e')),
        );
      }
    }
  }

  Future<void> _loadStats() async {
    try {
      final data = await _apiService.getContractStats();
      if (mounted) {
        setState(() => _stats = ContractStats.fromJson(data));
      }
    } catch (_) {}
  }

  Future<void> _deleteContract(String id) async {
    try {
      await _apiService.deleteContract(id);
      setState(() {
        _contracts.removeWhere((c) => c.id == id);
        _total--;
        if (_selectedContract?.id == id) _selectedContract = null;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Contract deleted'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Delete failed: $e')),
        );
      }
    }
  }

  String _formatDate(DateTime date) {
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[date.month - 1]} ${date.day}, ${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'validated':
        return Colors.green;
      case 'deployed':
        return AppTheme.neonCyan;
      case 'archived':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  IconData _statusIcon(String status) {
    switch (status) {
      case 'validated':
        return LucideIcons.checkCircle2;
      case 'deployed':
        return LucideIcons.rocket;
      case 'archived':
        return LucideIcons.archive;
      default:
        return LucideIcons.fileCode2;
    }
  }

  int get _totalPages => (_total / _pageSize).ceil();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgPrimary,
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(LucideIcons.clock, color: AppTheme.neonCyan, size: 20),
            const SizedBox(width: 8),
            RichText(
              text: TextSpan(
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      fontFamily: 'SpaceGrotesk',
                    ),
                children: const [
                  TextSpan(text: 'Contract '),
                  TextSpan(text: 'History', style: TextStyle(color: AppTheme.neonCyan)),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Stack(
        children: [
          const Positioned.fill(child: AnimatedBackground()),
          SafeArea(
            child: Column(
              children: [
                // Stats bar
                if (_stats != null) _buildStatsBar(),

                // Search & Filters
                _buildControls(),

                // Contract list
                Expanded(
                  child: _loading
                      ? const Center(
                          child: CircularProgressIndicator(color: AppTheme.neonCyan),
                        )
                      : _contracts.isEmpty
                          ? _buildEmptyState()
                          : _buildContractList(),
                ),

                // Pagination
                if (!_loading && _totalPages > 1) _buildPagination(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          _buildStatItem('Total', _stats!.total, AppTheme.neonCyan),
          _buildStatItem('Success', _stats!.successful, Colors.green),
          _buildStatItem('Deployed', _stats!.deployed, AppTheme.neonPurple),
          _buildStatItem('Networks', _stats!.byNetwork.length, Colors.orange),
        ],
      ),
    ).animate().fadeIn();
  }

  Widget _buildStatItem(String label, int value, Color color) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.15)),
        ),
        child: Column(
          children: [
            Text(
              value.toString(),
              style: TextStyle(
                color: color,
                fontSize: 18,
                fontWeight: FontWeight.bold,
                fontFamily: 'SpaceGrotesk',
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.5),
                fontSize: 10,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildControls() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Search bar
          TextField(
            controller: _searchController,
            style: const TextStyle(color: Colors.white, fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Search contracts...',
              hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.3)),
              prefixIcon: Icon(LucideIcons.search, size: 18, color: Colors.white.withValues(alpha: 0.4)),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.04),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppTheme.neonCyan),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
            onSubmitted: (_) {
              _page = 0;
              _loadContracts();
            },
          ),
          const SizedBox(height: 10),

          // Status filters
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['all', 'validated', 'deployed', 'draft', 'archived'].map((s) {
                final isActive = (s == 'all' && _statusFilter == null) || s == _statusFilter;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(
                      s == 'all' ? 'All' : s[0].toUpperCase() + s.substring(1),
                      style: TextStyle(
                        color: isActive ? AppTheme.neonCyan : Colors.white.withValues(alpha: 0.5),
                        fontSize: 12,
                      ),
                    ),
                    selected: isActive,
                    onSelected: (_) {
                      setState(() {
                        _statusFilter = s == 'all' ? null : s;
                        _page = 0;
                      });
                      _loadContracts();
                    },
                    backgroundColor: Colors.white.withValues(alpha: 0.04),
                    selectedColor: AppTheme.neonCyan.withValues(alpha: 0.1),
                    side: BorderSide(
                      color: isActive ? AppTheme.neonCyan.withValues(alpha: 0.3) : Colors.white.withValues(alpha: 0.08),
                    ),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                );
              }).toList(),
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
          Icon(LucideIcons.fileCode2, size: 48, color: Colors.white.withValues(alpha: 0.2)),
          const SizedBox(height: 16),
          const Text(
            'No contracts yet',
            style: TextStyle(color: Colors.white70, fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Text(
            'Generate your first smart contract to see it here.',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.4), fontSize: 13),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => Navigator.pushNamed(context, '/smart-contract'),
            icon: const Icon(LucideIcons.zap, size: 16),
            label: const Text('Generate Contract'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.neonCyan.withValues(alpha: 0.15),
              foregroundColor: AppTheme.neonCyan,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: BorderSide(color: AppTheme.neonCyan.withValues(alpha: 0.3)),
              ),
            ),
          ),
        ],
      ),
    ).animate().fadeIn();
  }

  Widget _buildContractList() {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: _contracts.length,
      itemBuilder: (context, index) {
        final contract = _contracts[index];
        return _buildContractCard(contract, index);
      },
    );
  }

  Widget _buildContractCard(ContractHistory contract, int index) {
    final statusColor = _statusColor(contract.status);
    return GestureDetector(
      onTap: () => _showContractDetail(contract),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.03),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    contract.contractName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'SpaceGrotesk',
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: statusColor.withValues(alpha: 0.2)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(_statusIcon(contract.status), size: 10, color: statusColor),
                          const SizedBox(width: 4),
                          Text(
                            contract.status,
                            style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: () => _confirmDelete(contract.id),
                      child: Icon(LucideIcons.trash2, size: 14, color: Colors.white.withValues(alpha: 0.3)),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Prompt
            Text(
              contract.userPrompt,
              style: TextStyle(color: Colors.white.withValues(alpha: 0.4), fontSize: 12),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 10),

            // Meta
            Row(
              children: [
                Icon(LucideIcons.calendar, size: 11, color: Colors.white.withValues(alpha: 0.3)),
                const SizedBox(width: 4),
                Text(
                  _formatDate(contract.createdAt),
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.3), fontSize: 11),
                ),
                if (contract.totalIterations != null) ...[
                  const SizedBox(width: 12),
                  Icon(LucideIcons.hash, size: 11, color: Colors.white.withValues(alpha: 0.3)),
                  const SizedBox(width: 2),
                  Text(
                    '${contract.totalIterations} iter',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.3), fontSize: 11),
                  ),
                ],
                if (contract.success) ...[
                  const SizedBox(width: 12),
                  Icon(LucideIcons.checkCircle2, size: 11, color: Colors.green.shade300),
                  const SizedBox(width: 2),
                  Text(
                    'Compiled',
                    style: TextStyle(color: Colors.green.shade300, fontSize: 11),
                  ),
                ],
                if (contract.deploymentNetwork != null) ...[
                  const SizedBox(width: 12),
                  Icon(LucideIcons.rocket, size: 11, color: AppTheme.neonPurple),
                  const SizedBox(width: 2),
                  Text(
                    contract.deploymentNetwork!,
                    style: const TextStyle(color: AppTheme.neonPurple, fontSize: 11),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    ).animate().fadeIn(delay: Duration(milliseconds: index * 50)).slideY(begin: 0.1);
  }

  void _confirmDelete(String id) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardSurface,
        title: const Text('Delete Contract', style: TextStyle(color: Colors.white)),
        content: const Text('Are you sure?', style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _deleteContract(id);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showContractDetail(ContractHistory contract) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.85,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (_, scrollController) => Container(
          decoration: BoxDecoration(
            color: AppTheme.bgPrimary,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
          ),
          child: Column(
            children: [
              // Handle
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // Header
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        contract.contractName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'SpaceGrotesk',
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(LucideIcons.x, color: Colors.white54),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),

              // Content
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    // Prompt
                    _buildDetailSection('ORIGINAL PROMPT', contract.userPrompt),
                    const SizedBox(height: 16),

                    // Code
                    if (contract.solidityCode != null && contract.solidityCode!.isNotEmpty) ...[
                      _buildCodeSection(contract.solidityCode!),
                      const SizedBox(height: 16),
                    ],

                    // Meta
                    _buildMetaSection(contract),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailSection(String title, String content) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.4),
            fontSize: 11,
            fontWeight: FontWeight.bold,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.03),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            content,
            style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 13, height: 1.5),
          ),
        ),
      ],
    );
  }

  Widget _buildCodeSection(String code) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'SOLIDITY CODE',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.4),
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
            GestureDetector(
              onTap: () {
                Clipboard.setData(ClipboardData(text: code));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Code copied!'), duration: Duration(seconds: 1)),
                );
              },
              child: Row(
                children: [
                  Icon(LucideIcons.copy, size: 12, color: Colors.white.withValues(alpha: 0.4)),
                  const SizedBox(width: 4),
                  Text('Copy', style: TextStyle(color: Colors.white.withValues(alpha: 0.4), fontSize: 11)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Text(
              code,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 11,
                fontFamily: 'JetBrainsMono',
                height: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMetaSection(ContractHistory contract) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'DETAILS',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.4),
            fontSize: 11,
            fontWeight: FontWeight.bold,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _buildMetaChip('Status', contract.status, _statusColor(contract.status)),
            _buildMetaChip('Created', _formatDate(contract.createdAt), Colors.white54),
            if (contract.totalIterations != null)
              _buildMetaChip('Iterations', contract.totalIterations.toString(), Colors.white54),
            if (contract.success)
              _buildMetaChip('Compiled', 'Yes', Colors.green),
            if (contract.deploymentNetwork != null)
              _buildMetaChip('Network', contract.deploymentNetwork!, AppTheme.neonPurple),
            if (contract.deploymentAddress != null)
              _buildMetaChip('Address', '${contract.deploymentAddress!.substring(0, 10)}...', AppTheme.neonCyan),
          ],
        ),
      ],
    );
  }

  Widget _buildMetaChip(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.3), fontSize: 10)),
        const SizedBox(height: 2),
        Text(value, style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w500)),
      ],
    );
  }

  Widget _buildPagination() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            icon: const Icon(LucideIcons.chevronLeft, size: 18),
            color: _page > 0 ? AppTheme.neonCyan : Colors.white24,
            onPressed: _page > 0
                ? () {
                    setState(() => _page--);
                    _loadContracts();
                  }
                : null,
          ),
          Text(
            'Page ${_page + 1} of $_totalPages',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 13),
          ),
          IconButton(
            icon: const Icon(LucideIcons.chevronRight, size: 18),
            color: _page < _totalPages - 1 ? AppTheme.neonCyan : Colors.white24,
            onPressed: _page < _totalPages - 1
                ? () {
                    setState(() => _page++);
                    _loadContracts();
                  }
                : null,
          ),
        ],
      ),
    );
  }
}
