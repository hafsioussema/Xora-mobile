/// Standalone Security Audit Screen
/// Allows importing a contract (paste, history, or file) and running a full AI audit.

import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/security_audit_model.dart';
import '../../models/contract_history_model.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/animated_background.dart';

class SecurityAuditScreen extends StatefulWidget {
  const SecurityAuditScreen({super.key});

  @override
  State<SecurityAuditScreen> createState() => _SecurityAuditScreenState();
}

class _SecurityAuditScreenState extends State<SecurityAuditScreen>
    with TickerProviderStateMixin {
  // ── Import ──
  final TextEditingController _codeController = TextEditingController();
  int _importTab = 0; // 0=paste, 1=history
  List<ContractHistory> _historyContracts = [];
  bool _loadingHistory = false;

  // ── Audit ──
  SecurityAuditResult? _auditResult;
  bool _isAuditing = false;
  int _auditStage = 0; // 0-4
  String? _error;

  // ── Animation ──
  late AnimationController _scoreAnimCtrl;
  late Animation<double> _scoreAnim;
  late AnimationController _pulseCtrl;

  final _stageLabels = [
    'Parsing contract...',
    'Static analysis...',
    'AI deep scan...',
    'Gas analysis...',
    'Generating report...',
  ];

  @override
  void initState() {
    super.initState();
    _scoreAnimCtrl = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _scoreAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _scoreAnimCtrl, curve: Curves.easeOutCubic),
    );
    _pulseCtrl = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _codeController.dispose();
    _scoreAnimCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  // ── Load history ──
  Future<void> _loadHistory() async {
    setState(() => _loadingHistory = true);
    try {
      final data = await ApiService().getContracts(limit: 30);
      final list = (data['contracts'] as List<dynamic>?)
              ?.map((e) => ContractHistory.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [];
      setState(() => _historyContracts = list);
    } catch (_) {}
    setState(() => _loadingHistory = false);
  }

  // ── Select from history ──
  void _selectContract(ContractHistory c) {
    _codeController.text = c.solidityCode ?? '';
    setState(() => _importTab = 0);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Loaded: ${c.contractName}'),
        backgroundColor: AppTheme.neonGreen.withOpacity(0.9),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // ── Run audit ──
  Future<void> _startAudit() async {
    final code = _codeController.text.trim();
    if (code.isEmpty) return;

    setState(() {
      _isAuditing = true;
      _auditResult = null;
      _error = null;
      _auditStage = 0;
    });

    try {
      // Simulate pipeline stages
      for (int i = 0; i < 2; i++) {
        await Future.delayed(const Duration(milliseconds: 700));
        if (!mounted) return;
        setState(() => _auditStage = i + 1);
      }

      // Stage 2: actual API call
      setState(() => _auditStage = 2);
      final nameMatch = RegExp(r'(?:contract|interface|library)\s+(\w+)').firstMatch(code);
      final name = nameMatch?.group(1) ?? 'Unknown';

      final json = await ApiService().auditContract(code, contractName: name);
      final result = SecurityAuditResult.fromJson(json);

      // Remaining stages
      setState(() => _auditStage = 3);
      await Future.delayed(const Duration(milliseconds: 500));
      setState(() => _auditStage = 4);
      await Future.delayed(const Duration(milliseconds: 300));

      setState(() => _auditResult = result);
      _scoreAnimCtrl.forward(from: 0);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _isAuditing = false);
    }
  }

  void _resetAudit() {
    setState(() {
      _auditResult = null;
      _error = null;
      _auditStage = 0;
    });
  }

  // ── Colors ──
  Color _scoreColor(int score) {
    if (score >= 80) return const Color(0xFF22C55E);
    if (score >= 50) return const Color(0xFFEAB308);
    return const Color(0xFFEF4444);
  }

  Color _sevColor(String sev) {
    switch (sev) {
      case 'critical':
        return const Color(0xFFEF4444);
      case 'high':
        return const Color(0xFFF97316);
      case 'medium':
        return const Color(0xFFEAB308);
      case 'low':
        return const Color(0xFF3B82F6);
      default:
        return const Color(0xFF6B7280);
    }
  }

  IconData _badgeIcon(String badge) {
    switch (badge) {
      case 'Safe':
        return Icons.verified_rounded;
      case 'Critical':
        return Icons.dangerous_rounded;
      default:
        return Icons.warning_amber_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgPrimary,
      body: Stack(
        children: [
          const Positioned.fill(child: AnimatedBackground()),
          SafeArea(
            child: Column(
              children: [
                _buildTopBar(),
                if (_isAuditing) _buildPipeline(),
                Expanded(
                  child: _isAuditing
                      ? _buildLoadingView()
                      : _auditResult != null
                          ? _buildResultView()
                          : _error != null
                              ? _buildErrorView()
                              : _buildImportView(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════
  //  TOP BAR
  // ═══════════════════════════════════════════
  Widget _buildTopBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.bgPrimary.withOpacity(0.85),
        border: Border(
          bottom: BorderSide(color: Colors.white.withOpacity(0.04)),
        ),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.04),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.arrow_back_ios_new, size: 18, color: Colors.white70),
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFEF4444), Color(0xFFF97316)],
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.shield, size: 20, color: Colors.white),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Security Audit Hub',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 17,
                color: Colors.white,
                letterSpacing: -0.3,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFEF4444).withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text(
              'AUDITOR',
              style: TextStyle(
                color: Color(0xFFEF4444),
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════
  //  PIPELINE STEPPER
  // ═══════════════════════════════════════════
  Widget _buildPipeline() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: List.generate(5, (i) {
          final isDone = i < _auditStage;
          final isActive = i == _auditStage;
          return Expanded(
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isDone
                        ? const Color(0xFF22C55E).withOpacity(0.2)
                        : isActive
                            ? const Color(0xFFEF4444).withOpacity(0.2)
                            : Colors.white.withOpacity(0.04),
                    border: Border.all(
                      color: isDone
                          ? const Color(0xFF22C55E)
                          : isActive
                              ? const Color(0xFFEF4444)
                              : Colors.white12,
                      width: 1.5,
                    ),
                  ),
                  child: Center(
                    child: isDone
                        ? const Icon(Icons.check, size: 14, color: Color(0xFF22C55E))
                        : isActive
                            ? const SizedBox(
                                width: 12,
                                height: 12,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Color(0xFFEF4444),
                                ),
                              )
                            : Text(
                                '${i + 1}',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.white.withOpacity(0.3),
                                ),
                              ),
                  ),
                ),
                if (i < 4)
                  Expanded(
                    child: Container(
                      height: 1.5,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      color: isDone
                          ? const Color(0xFF22C55E).withOpacity(0.3)
                          : Colors.white.withOpacity(0.06),
                    ),
                  ),
              ],
            ),
          );
        }),
      ),
    );
  }

  // ═══════════════════════════════════════════
  //  IMPORT VIEW
  // ═══════════════════════════════════════════
  Widget _buildImportView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Tabs
          GlassCard(
            padding: const EdgeInsets.all(4),
            child: Row(
              children: [
                _buildTab(0, Icons.content_paste, 'Paste Code'),
                const SizedBox(width: 4),
                _buildTab(1, Icons.history, 'From History'),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Tab content
          if (_importTab == 0) _buildPasteTab(),
          if (_importTab == 1) _buildHistoryTab(),

          const SizedBox(height: 20),

          // Launch button
          _buildLaunchButton(),
        ],
      ),
    );
  }

  Widget _buildTab(int index, IconData icon, String label) {
    final isActive = _importTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() => _importTab = index);
          if (index == 1 && _historyContracts.isEmpty) _loadHistory();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isActive ? const Color(0xFFEF4444).withOpacity(0.12) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: isActive
                ? Border.all(color: const Color(0xFFEF4444).withOpacity(0.3))
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon,
                  size: 16,
                  color: isActive ? const Color(0xFFEF4444) : Colors.white38),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                  color: isActive ? const Color(0xFFEF4444) : Colors.white38,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPasteTab() {
    return GlassCard(
      padding: const EdgeInsets.all(0),
      child: Column(
        children: [
          // Header bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.02),
              border: Border(
                bottom: BorderSide(color: Colors.white.withOpacity(0.04)),
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.code, size: 14, color: Colors.white38),
                const SizedBox(width: 8),
                const Text(
                  'Solidity Code',
                  style: TextStyle(fontSize: 11, color: Colors.white38, fontWeight: FontWeight.w600),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () async {
                    final data = await Clipboard.getData(Clipboard.kTextPlain);
                    if (data?.text != null) {
                      _codeController.text = data!.text!;
                      setState(() {});
                    }
                  },
                  child: Row(
                    children: [
                      Icon(Icons.content_paste, size: 12, color: Colors.white.withOpacity(0.3)),
                      const SizedBox(width: 4),
                      Text('Paste', style: TextStyle(fontSize: 10, color: Colors.white.withOpacity(0.3))),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Code input
          Container(
            height: 260,
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _codeController,
              maxLines: null,
              expands: true,
              style: const TextStyle(
                fontFamily: 'JetBrains Mono',
                fontSize: 12,
                color: Colors.white70,
                height: 1.5,
              ),
              decoration: const InputDecoration(
                border: InputBorder.none,
                hintText: '// Paste your Solidity code here...\npragma solidity ^0.8.20;\n\ncontract MyContract {\n    ...\n}',
                hintStyle: TextStyle(color: Colors.white12, fontSize: 12),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryTab() {
    if (_loadingHistory) {
      return const SizedBox(
        height: 200,
        child: Center(
          child: CircularProgressIndicator(color: Color(0xFFEF4444), strokeWidth: 2),
        ),
      );
    }
    if (_historyContracts.isEmpty) {
      return SizedBox(
        height: 200,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.history, size: 32, color: Colors.white.withOpacity(0.1)),
              const SizedBox(height: 8),
              Text(
                'No contracts yet',
                style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.3)),
              ),
            ],
          ),
        ),
      );
    }
    return Column(
      children: _historyContracts.map((c) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: GlassCard(
            padding: const EdgeInsets.all(12),
            child: InkWell(
              onTap: () => _selectContract(c),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF4444).withOpacity(0.08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.description, size: 18, color: Color(0xFFEF4444)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c.contractName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          c.createdAt != null
                              ? '${c.createdAt!.day}/${c.createdAt!.month}/${c.createdAt!.year}'
                              : '',
                          style: TextStyle(fontSize: 10, color: Colors.white.withOpacity(0.3)),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, size: 18, color: Colors.white24),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildLaunchButton() {
    final hasCode = _codeController.text.trim().isNotEmpty;
    return GestureDetector(
      onTap: hasCode ? _startAudit : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          gradient: hasCode
              ? const LinearGradient(colors: [Color(0xFFEF4444), Color(0xFFF97316)])
              : null,
          color: hasCode ? null : Colors.white.withOpacity(0.04),
          borderRadius: BorderRadius.circular(14),
          boxShadow: hasCode
              ? [
                  BoxShadow(
                    color: const Color(0xFFEF4444).withOpacity(0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.play_arrow_rounded,
                size: 22, color: hasCode ? Colors.white : Colors.white24),
            const SizedBox(width: 8),
            Text(
              'Launch Audit',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 15,
                color: hasCode ? Colors.white : Colors.white24,
                letterSpacing: -0.3,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════
  //  LOADING VIEW
  // ═══════════════════════════════════════════
  Widget _buildLoadingView() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _pulseCtrl,
            builder: (_, child) {
              return Transform.scale(
                scale: 1 + _pulseCtrl.value * 0.08,
                child: child,
              );
            },
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [Color(0xFFEF4444), Color(0xFFF97316)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFEF4444).withOpacity(0.3),
                    blurRadius: 30,
                  ),
                ],
              ),
              child: const Center(
                child: Icon(Icons.shield, size: 36, color: Colors.white),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            _stageLabels[_auditStage.clamp(0, 4)],
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Stage ${_auditStage + 1}/5',
            style: TextStyle(color: Colors.white.withOpacity(0.3), fontSize: 11),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════
  //  ERROR VIEW
  // ═══════════════════════════════════════════
  Widget _buildErrorView() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, size: 48, color: Color(0xFFEF4444)),
          const SizedBox(height: 16),
          const Text(
            'Audit Failed',
            style: TextStyle(color: Color(0xFFEF4444), fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              _error ?? '',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 12),
            ),
          ),
          const SizedBox(height: 24),
          GestureDetector(
            onTap: _resetAudit,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFEF4444).withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'Try Again',
                style: TextStyle(color: Color(0xFFEF4444), fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════
  //  RESULT VIEW
  // ═══════════════════════════════════════════
  Widget _buildResultView() {
    final audit = _auditResult!;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Score card
          _buildScoreCard(audit),
          const SizedBox(height: 16),

          // Categories
          _buildCategoriesCard(audit),
          const SizedBox(height: 16),

          // Vulnerabilities
          if (audit.vulnerabilities.isNotEmpty) ...[
            _buildVulnerabilitiesCard(audit),
            const SizedBox(height: 16),
          ],

          // Gas Optimizations
          if (audit.gasOptimizations.isNotEmpty) ...[
            _buildListCard('Gas Optimizations', Icons.local_fire_department, const Color(0xFFF97316), audit.gasOptimizations),
            const SizedBox(height: 16),
          ],

          // Best Practices
          if (audit.bestPractices.isNotEmpty) ...[
            _buildListCard('Best Practices', Icons.check_circle_outline, const Color(0xFF22C55E), audit.bestPractices),
            const SizedBox(height: 16),
          ],

          // Summary
          _buildSummaryCard(audit),
          const SizedBox(height: 16),

          // Actions
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    _copyReport(audit);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: const Text('Report copied!'),
                        backgroundColor: AppTheme.neonGreen.withOpacity(0.9),
                      ),
                    );
                  },
                  child: GlassCard(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(Icons.copy, size: 16, color: Colors.white70),
                        SizedBox(width: 8),
                        Text('Copy Report', style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: _resetAudit,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFFEF4444), Color(0xFFF97316)]),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(Icons.refresh, size: 16, color: Colors.white),
                        SizedBox(width: 8),
                        Text('New Audit', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  // ── Score Card with animated ring ──
  Widget _buildScoreCard(SecurityAuditResult audit) {
    return GlassCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          AnimatedBuilder(
            animation: _scoreAnim,
            builder: (_, __) {
              return SizedBox(
                width: 140,
                height: 140,
                child: CustomPaint(
                  painter: _ScoreRingPainter(
                    score: audit.overallScore,
                    progress: _scoreAnim.value,
                    color: _scoreColor(audit.overallScore),
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${(audit.overallScore * _scoreAnim.value).round()}',
                          style: TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.w800,
                            color: _scoreColor(audit.overallScore),
                            height: 1,
                          ),
                        ),
                        Text(
                          '/ 100',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.white.withOpacity(0.3),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          // Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: _scoreColor(audit.overallScore).withOpacity(0.12),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: _scoreColor(audit.overallScore).withOpacity(0.3),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(_badgeIcon(audit.badge), size: 16, color: _scoreColor(audit.overallScore)),
                const SizedBox(width: 6),
                Text(
                  audit.badge,
                  style: TextStyle(
                    color: _scoreColor(audit.overallScore),
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Stats
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _miniStat('Vulnerabilities', '${audit.vulnerabilities.length}', const Color(0xFFEF4444)),
              _miniStat('Lines', '${audit.linesOfCode}', Colors.white38),
              _miniStat('Categories', '${audit.categories.length}', const Color(0xFF8B5CF6)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color)),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(fontSize: 9, color: Colors.white.withOpacity(0.3))),
      ],
    );
  }

  // ── Categories ──
  Widget _buildCategoriesCard(SecurityAuditResult audit) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.category, size: 14, color: Color(0xFF8B5CF6)),
              const SizedBox(width: 8),
              const Text('Security Categories',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: Colors.white)),
            ],
          ),
          const SizedBox(height: 12),
          ...audit.categories.map((cat) {
            final pct = cat.maxScore > 0 ? cat.score / cat.maxScore : 0.0;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                children: [
                  Row(
                    children: [
                      Text(cat.icon, style: const TextStyle(fontSize: 14)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(cat.category,
                            style: const TextStyle(fontSize: 11, color: Colors.white70)),
                      ),
                      Text(
                        '${cat.score}/${cat.maxScore}',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: _scoreColor(cat.score)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: pct,
                      minHeight: 4,
                      backgroundColor: Colors.white.withOpacity(0.04),
                      valueColor: AlwaysStoppedAnimation(_scoreColor((pct * 100).round())),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // ── Vulnerabilities ──
  Widget _buildVulnerabilitiesCard(SecurityAuditResult audit) {
    final sorted = List<Vulnerability>.from(audit.vulnerabilities)
      ..sort((a, b) => _sevRank(b.severity) - _sevRank(a.severity));

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.bug_report, size: 14, color: Color(0xFFEF4444)),
              const SizedBox(width: 8),
              const Text('Vulnerabilities',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: Colors.white)),
              const Spacer(),
              Text('${sorted.length}', style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(0.3))),
            ],
          ),
          const SizedBox(height: 12),
          ...sorted.map((v) => _buildVulnItem(v)),
        ],
      ),
    );
  }

  Widget _buildVulnItem(Vulnerability v) {
    final isExpanded = v.id == _expandedVulnId;
    return GestureDetector(
      onTap: () => setState(() => _expandedVulnId = isExpanded ? null : v.id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: _sevColor(v.severity).withOpacity(isExpanded ? 0.06 : 0.02),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: _sevColor(v.severity).withOpacity(isExpanded ? 0.2 : 0.06),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _sevColor(v.severity),
                    boxShadow: [
                      BoxShadow(color: _sevColor(v.severity).withOpacity(0.5), blurRadius: 6),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    v.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                      color: Colors.white,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: _sevColor(v.severity).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    v.severity.toUpperCase(),
                    style: TextStyle(
                      fontSize: 8,
                      fontWeight: FontWeight.w700,
                      color: _sevColor(v.severity),
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                  size: 16,
                  color: Colors.white24,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              v.description,
              maxLines: isExpanded ? 10 : 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(0.5), height: 1.4),
            ),
            if (isExpanded) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF22C55E).withOpacity(0.05),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFF22C55E).withOpacity(0.1)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('💡 ', style: TextStyle(fontSize: 12)),
                    Expanded(
                      child: Text(
                        v.recommendation,
                        style: const TextStyle(fontSize: 11, color: Color(0xFF22C55E), height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
              if (v.lineNumbers.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  'Lines: ${v.lineNumbers.join(", ")}',
                  style: TextStyle(fontSize: 9, color: Colors.white.withOpacity(0.25)),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  String? _expandedVulnId;
  int _sevRank(String sev) {
    switch (sev) {
      case 'critical': return 5;
      case 'high': return 4;
      case 'medium': return 3;
      case 'low': return 2;
      default: return 1;
    }
  }

  // ── Generic List Card ──
  Widget _buildListCard(String title, IconData icon, Color color, List<String> items) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 8),
              Text(title,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: Colors.white)),
            ],
          ),
          const SizedBox(height: 12),
          ...items.map((item) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 5),
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: color.withOpacity(0.6)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    item,
                    style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(0.6), height: 1.4),
                  ),
                ),
              ],
            ),
          )),
        ],
      ),
    );
  }

  // ── Summary ──
  Widget _buildSummaryCard(SecurityAuditResult audit) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.summarize, size: 14, color: Colors.white38),
              SizedBox(width: 8),
              Text('Summary',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: Colors.white)),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            audit.summary,
            style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.6), height: 1.5),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(Icons.access_time, size: 10, color: Colors.white.withOpacity(0.2)),
              const SizedBox(width: 4),
              Text(
                audit.auditedAt,
                style: TextStyle(fontSize: 9, color: Colors.white.withOpacity(0.2)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Copy report ──
  void _copyReport(SecurityAuditResult audit) {
    final buf = StringBuffer();
    buf.writeln('=== AUDIT REPORT: ${audit.contractName ?? "Unknown"} ===');
    buf.writeln('Score: ${audit.overallScore}/100 (${audit.badge})');
    buf.writeln('Lines: ${audit.linesOfCode}');
    buf.writeln('Date: ${audit.auditedAt}');
    buf.writeln();
    buf.writeln('--- VULNERABILITIES ---');
    for (final v in audit.vulnerabilities) {
      buf.writeln('[${v.severity.toUpperCase()}] ${v.title}: ${v.description} → ${v.recommendation}');
    }
    buf.writeln();
    buf.writeln('--- GAS OPTIMIZATIONS ---');
    for (final g in audit.gasOptimizations) {
      buf.writeln('• $g');
    }
    buf.writeln();
    buf.writeln('--- BEST PRACTICES ---');
    for (final b in audit.bestPractices) {
      buf.writeln('✓ $b');
    }
    buf.writeln();
    buf.writeln('Summary: ${audit.summary}');
    Clipboard.setData(ClipboardData(text: buf.toString()));
  }
}

// ═══════════════════════════════════════════
//  Score Ring Painter
// ═══════════════════════════════════════════
class _ScoreRingPainter extends CustomPainter {
  final int score;
  final double progress;
  final Color color;

  _ScoreRingPainter({required this.score, required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 8;

    // Background ring
    final bgPaint = Paint()
      ..color = Colors.white.withOpacity(0.04)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, bgPaint);

    // Score arc
    final fgPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;
    final sweepAngle = 2 * pi * (score / 100) * progress;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -pi / 2,
      sweepAngle,
      false,
      fgPaint,
    );

    // Glow
    final glowPaint = Paint()
      ..color = color.withOpacity(0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 16
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -pi / 2,
      sweepAngle,
      false,
      glowPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ScoreRingPainter old) =>
      old.progress != progress || old.score != score;
}
