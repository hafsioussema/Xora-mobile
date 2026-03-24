/// Cross-Chain Smart Contract Migration Screen
/// Mirrors web's app/migrate/page.tsx — full migration pipeline with
/// auto-detection, chain selector, options, dual editor, pipeline stepper,
/// stats grid, tabs (code/compatibility/notes/tests).

import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/migration_model.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/animated_background.dart';

class CrossChainMigrationScreen extends StatefulWidget {
  const CrossChainMigrationScreen({super.key});

  @override
  State<CrossChainMigrationScreen> createState() => _CrossChainMigrationScreenState();
}

class _CrossChainMigrationScreenState extends State<CrossChainMigrationScreen>
    with TickerProviderStateMixin {
  // ── State ──
  final TextEditingController _sourceCodeCtrl = TextEditingController();
  BlockchainEcosystem? _targetChain;
  BlockchainEcosystem? _sourceChainOverride;
  ChainDetectionResult? _detection;
  MigrationResponse? _result;
  bool _isProcessing = false;
  String _processingMessage = '';
  bool _copied = false;
  int _activeTab = 0; // 0=code, 1=compatibility, 2=notes, 3=tests
  bool _showSourceChains = false;

  // Options
  bool _preserveComments = true;
  bool _optimizeForTarget = true;
  bool _includeTests = false;
  final TextEditingController _customInstructionsCtrl = TextEditingController();

  // Pipeline
  int _pipelineStep = -1; // -1 = idle
  final _pipelineLabels = ['Detect Chain', 'Analyze Compatibility', 'AI Translation', 'Self-Review'];
  final _pipelineStatus = <String>['waiting', 'waiting', 'waiting', 'waiting'];

  // Deployment
  MigrationDeploymentInfo? _deployInfo;
  MigrationDeployResponse? _deployResult;
  bool _isDeploying = false;
  String _selectedNetwork = '';

  // Animation
  late AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _sourceCodeCtrl.dispose();
    _customInstructionsCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  // ── Auto-detect on code paste ──
  Future<void> _handleCodeChange(String code) async {
    setState(() {
      _result = null;
    });
    if (code.trim().length > 30) {
      try {
        final json = await ApiService().detectChain(code);
        setState(() => _detection = ChainDetectionResult.fromJson(json));
      } catch (_) {}
    } else {
      setState(() => _detection = null);
    }
  }

  // ── Get effective source chain ──
  BlockchainEcosystem? get _sourceChainDisplay {
    if (_sourceChainOverride != null) return _sourceChainOverride;
    return _detection?.detectedChain;
  }

  bool get _canMigrate =>
      _sourceCodeCtrl.text.trim().length > 20 && _targetChain != null && !_isProcessing;

  // ── MAIN MIGRATION HANDLER ──
  Future<void> _handleMigrate() async {
    if (!_canMigrate) {
      _showSnack('Please paste your source code and select a target chain', isError: true);
      return;
    }

    setState(() {
      _isProcessing = true;
      _result = null;
      _activeTab = 0;
      _pipelineStep = -1;
      for (int i = 0; i < 4; i++) _pipelineStatus[i] = 'waiting';
    });

    try {
      // Step 1: Detection
      _updatePipeline(0, 'running');
      setState(() => _processingMessage = 'Analyzing source code and detecting blockchain...');
      await Future.delayed(const Duration(milliseconds: 400));
      _updatePipeline(0, 'done');

      // Step 2: Compatibility
      _updatePipeline(1, 'running');
      setState(() => _processingMessage = 'Evaluating cross-chain compatibility...');
      await Future.delayed(const Duration(milliseconds: 300));
      _updatePipeline(1, 'done');

      // Step 3: AI Translation
      _updatePipeline(2, 'running');
      setState(() => _processingMessage = 'AI is translating your contract...');

      final json = await ApiService().migrateContract(
        sourceCode: _sourceCodeCtrl.text,
        targetChain: _targetChain!.name,
        sourceChain: _sourceChainOverride?.name,
        preserveComments: _preserveComments,
        optimizeForTarget: _optimizeForTarget,
        includeTests: _includeTests,
        customInstructions: _customInstructionsCtrl.text.isNotEmpty ? _customInstructionsCtrl.text : null,
      );
      _updatePipeline(2, 'done');

      // Step 4: Review
      _updatePipeline(3, 'running');
      setState(() => _processingMessage = 'Self-reviewing migration quality...');
      await Future.delayed(const Duration(milliseconds: 300));
      _updatePipeline(3, 'done');

      final migrationResult = MigrationResponse.fromJson(json);
      setState(() => _result = migrationResult);
      _showSnack('Migration complete! ${migrationResult.stats.confidenceScore}% confidence');

      // Fetch deployment info
      _fetchDeployInfo();
    } catch (e) {
      final failedIdx = _pipelineStatus.indexOf('running');
      if (failedIdx >= 0) _updatePipeline(failedIdx, 'error');
      _showSnack('Migration failed: $e', isError: true);
    } finally {
      setState(() {
        _isProcessing = false;
        _processingMessage = '';
      });
    }
  }

  void _updatePipeline(int idx, String status) {
    setState(() {
      _pipelineStatus[idx] = status;
      _pipelineStep = idx;
    });
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? const Color(0xFFEF4444) : AppTheme.neonGreen.withOpacity(0.9),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _copyToClipboard(String text) {
    Clipboard.setData(ClipboardData(text: text));
    setState(() => _copied = true);
    _showSnack('Copied to clipboard');
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  // ── Fetch deployment info ──
  Future<void> _fetchDeployInfo() async {
    if (_targetChain == null) return;
    try {
      final json = await ApiService().getDeploymentInfo(_targetChain!.name);
      final info = MigrationDeploymentInfo.fromJson(json);
      setState(() {
        _deployInfo = info;
        if (info.availableTestnets.isNotEmpty) {
          _selectedNetwork = info.availableTestnets.first.id;
        }
      });
    } catch (_) {
      setState(() => _deployInfo = null);
    }
  }

  // ── Deploy migrated contract ──
  Future<void> _handleDeploy() async {
    if (_result == null || _targetChain == null) return;
    setState(() {
      _isDeploying = true;
      _deployResult = null;
    });
    try {
      final json = await ApiService().deployMigratedContract(
        migrationId: _result!.migrationId,
        migratedCode: _result!.migratedCode,
        targetChain: _targetChain!.name,
        network: _selectedNetwork.isNotEmpty ? _selectedNetwork : null,
      );
      final res = MigrationDeployResponse.fromJson(json);
      setState(() => _deployResult = res);
      if (res.deployed && res.contractAddress != null) {
        _showSnack('Deployed! Contract: ${res.contractAddress!.substring(0, 10)}...');
      } else if (!res.deployed && res.deploymentGuide != null) {
        _showSnack('Deployment guide generated');
      } else {
        _showSnack(res.error ?? 'Deployment failed', isError: true);
      }
    } catch (e) {
      _showSnack('Deployment failed: $e', isError: true);
    } finally {
      setState(() => _isDeploying = false);
    }
  }

  Color _sevColor(String sev) {
    switch (sev) {
      case 'critical': return const Color(0xFFEF4444);
      case 'high': return const Color(0xFFF97316);
      case 'medium': return const Color(0xFFEAB308);
      case 'low': return const Color(0xFF3B82F6);
      default: return const Color(0xFF6B7280);
    }
  }

  Color _scoreColor(int score) {
    if (score >= 70) return const Color(0xFF22C55E);
    if (score >= 40) return const Color(0xFFEAB308);
    return const Color(0xFFEF4444);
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
                Expanded(
                  child: _isProcessing
                      ? _buildProcessingOverlay()
                      : SingleChildScrollView(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildPipeline(),
                              const SizedBox(height: 12),
                              _buildFlowIndicator(),
                              if (_detection != null && _sourceChainOverride == null)
                                _buildDetectionInfo(),
                              if (_showSourceChains) _buildSourceChainSection(),
                              _buildTargetChainSection(),
                              const SizedBox(height: 16),
                              _buildOptions(),
                              const SizedBox(height: 16),
                              _buildSourceEditor(),
                              const SizedBox(height: 12),
                              _buildMigrateButton(),
                              const SizedBox(height: 12),
                              _buildTargetEditor(),
                              if (_result != null) ...[
                                const SizedBox(height: 20),
                                _buildStatsGrid(),
                                const SizedBox(height: 16),
                                _buildTabs(),
                                const SizedBox(height: 12),
                                _buildTabContent(),
                                const SizedBox(height: 20),
                                _buildDeploySection(),
                              ],
                              const SizedBox(height: 32),
                            ],
                          ),
                        ),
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
        border: Border(bottom: BorderSide(color: Colors.white.withOpacity(0.04))),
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
              gradient: const LinearGradient(colors: [Color(0xFF8B5CF6), Color(0xFF06B6D4)]),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.swap_horiz, size: 20, color: Colors.white),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Cross-Chain Migration',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17, color: Colors.white, letterSpacing: -0.3),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF8B5CF6).withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text(
              '16 CHAINS',
              style: TextStyle(color: Color(0xFF8B5CF6), fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 0.5),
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
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: List.generate(4, (i) {
          final status = _pipelineStatus[i];
          final isDone = status == 'done';
          final isActive = status == 'running';
          final isError = status == 'error';
          return Expanded(
            child: Row(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isDone
                        ? const Color(0xFF22C55E).withOpacity(0.2)
                        : isActive
                            ? const Color(0xFF8B5CF6).withOpacity(0.2)
                            : isError
                                ? const Color(0xFFEF4444).withOpacity(0.2)
                                : Colors.white.withOpacity(0.04),
                    border: Border.all(
                      color: isDone
                          ? const Color(0xFF22C55E)
                          : isActive
                              ? const Color(0xFF8B5CF6)
                              : isError
                                  ? const Color(0xFFEF4444)
                                  : Colors.white12,
                      width: 1.5,
                    ),
                  ),
                  child: Center(
                    child: isDone
                        ? const Icon(Icons.check, size: 13, color: Color(0xFF22C55E))
                        : isActive
                            ? const SizedBox(
                                width: 11,
                                height: 11,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF8B5CF6)),
                              )
                            : isError
                                ? const Icon(Icons.close, size: 13, color: Color(0xFFEF4444))
                                : Text('${i + 1}', style: TextStyle(fontSize: 9, color: Colors.white.withOpacity(0.3))),
                  ),
                ),
                if (i < 3)
                  Expanded(
                    child: Container(
                      height: 1.5,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      color: isDone ? const Color(0xFF22C55E).withOpacity(0.3) : Colors.white.withOpacity(0.06),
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
  //  FLOW INDICATOR (source → target)
  // ═══════════════════════════════════════════
  Widget _buildFlowIndicator() {
    if (_sourceChainDisplay == null && _targetChain == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (_sourceChainDisplay != null)
            _flowBadge(_sourceChainDisplay!, isPrimary: false)
          else
            _flowPlaceholder('Paste code'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: List.generate(3, (_) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Icon(Icons.arrow_forward, size: 14, color: Colors.white.withOpacity(0.2)),
              )),
            ),
          ),
          if (_targetChain != null)
            _flowBadge(_targetChain!, isPrimary: true)
          else
            _flowPlaceholder('Select target'),
        ],
      ),
    );
  }

  Widget _flowBadge(BlockchainEcosystem chain, {required bool isPrimary}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Color(chain.colorValue).withOpacity(0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Color(chain.colorValue).withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(chain.icon, style: const TextStyle(fontSize: 14)),
          const SizedBox(width: 6),
          Text(chain.displayName, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(chain.colorValue))),
          const SizedBox(width: 4),
          Text('(${chain.language})', style: TextStyle(fontSize: 9, color: Color(chain.colorValue).withOpacity(0.6))),
        ],
      ),
    );
  }

  Widget _flowPlaceholder(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.02),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Text(text, style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(0.3))),
    );
  }

  // ═══════════════════════════════════════════
  //  DETECTION INFO
  // ═══════════════════════════════════════════
  Widget _buildDetectionInfo() {
    final d = _detection!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFF8B5CF6).withOpacity(0.08),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.visibility, size: 12, color: Color(0xFF8B5CF6)),
                const SizedBox(width: 6),
                Text(
                  'Auto-detected: ${d.detectedChain.displayName} (${d.detectedLanguage}) — ${d.confidence}%',
                  style: const TextStyle(fontSize: 10, color: Color(0xFF8B5CF6)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () => setState(() => _showSourceChains = !_showSourceChains),
            child: Text(
              'Override?',
              style: TextStyle(fontSize: 10, color: Colors.white.withOpacity(0.4), decoration: TextDecoration.underline),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════
  //  SOURCE CHAIN OVERRIDE
  // ═══════════════════════════════════════════
  Widget _buildSourceChainSection() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Source Chain (override)',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white.withOpacity(0.5)),
          ),
          const SizedBox(height: 8),
          _buildChainGrid(
            selectedChain: _sourceChainOverride,
            onSelect: (chain) {
              setState(() {
                _sourceChainOverride = _sourceChainOverride == chain ? null : chain;
                _result = null;
              });
            },
            disabledChain: null,
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════
  //  TARGET CHAIN SELECTION
  // ═══════════════════════════════════════════
  Widget _buildTargetChainSection() {
    final sourceChain = _sourceChainOverride ?? _detection?.detectedChain;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Target Blockchain',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white.withOpacity(0.7)),
        ),
        const SizedBox(height: 8),
        ...ChainCategory.all.map((cat) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 6),
              child: Row(
                children: [
                  Container(width: 6, height: 6, decoration: BoxDecoration(shape: BoxShape.circle, color: Color(cat.color))),
                  const SizedBox(width: 6),
                  Text(cat.label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Color(cat.color).withOpacity(0.7))),
                ],
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: cat.chains.map((chain) {
                final isSelected = _targetChain == chain;
                final isDisabled = sourceChain == chain;
                return GestureDetector(
                  onTap: isDisabled ? null : () {
                    setState(() {
                      _targetChain = _targetChain == chain ? null : chain;
                      _result = null;
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Color(chain.colorValue).withOpacity(0.1)
                          : Colors.white.withOpacity(0.02),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isSelected
                            ? Color(chain.colorValue).withOpacity(0.5)
                            : Colors.white.withOpacity(0.06),
                      ),
                    ),
                    child: Opacity(
                      opacity: isDisabled ? 0.3 : 1,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(chain.icon, style: const TextStyle(fontSize: 18)),
                          const SizedBox(height: 3),
                          Text(chain.displayName, style: TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: isSelected ? Color(chain.colorValue) : Colors.white70)),
                          Text(chain.language, style: TextStyle(fontSize: 7, color: Colors.white.withOpacity(0.3))),
                          Text(chain.vmType, style: TextStyle(fontSize: 7, color: Colors.white.withOpacity(0.2))),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        )),
      ],
    );
  }

  Widget _buildChainGrid({
    required BlockchainEcosystem? selectedChain,
    required Function(BlockchainEcosystem) onSelect,
    BlockchainEcosystem? disabledChain,
  }) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: BlockchainEcosystem.values.map((chain) {
        final isSelected = selectedChain == chain;
        final isDisabled = disabledChain == chain;
        return GestureDetector(
          onTap: isDisabled ? null : () => onSelect(chain),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: isSelected ? Color(chain.colorValue).withOpacity(0.1) : Colors.white.withOpacity(0.02),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isSelected ? Color(chain.colorValue).withOpacity(0.5) : Colors.white.withOpacity(0.06),
              ),
            ),
            child: Opacity(
              opacity: isDisabled ? 0.3 : 1,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(chain.icon, style: const TextStyle(fontSize: 18)),
                  const SizedBox(height: 3),
                  Text(chain.displayName, style: TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: isSelected ? Color(chain.colorValue) : Colors.white70)),
                  Text(chain.language, style: TextStyle(fontSize: 7, color: Colors.white.withOpacity(0.3))),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  // ═══════════════════════════════════════════
  //  OPTIONS
  // ═══════════════════════════════════════════
  Widget _buildOptions() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _optionToggle('💬 Preserve Comments', _preserveComments, (v) => setState(() => _preserveComments = v)),
        _optionToggle('⚡ Optimize for Target', _optimizeForTarget, (v) => setState(() => _optimizeForTarget = v)),
        _optionToggle('🧪 Generate Tests', _includeTests, (v) => setState(() => _includeTests = v)),
      ],
    );
  }

  Widget _optionToggle(String label, bool value, Function(bool) onChanged) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: value ? const Color(0xFF8B5CF6).withOpacity(0.1) : Colors.white.withOpacity(0.02),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: value ? const Color(0xFF8B5CF6).withOpacity(0.3) : Colors.white.withOpacity(0.06)),
        ),
        child: Text(label, style: TextStyle(fontSize: 11, fontWeight: value ? FontWeight.w600 : FontWeight.w400, color: value ? const Color(0xFF8B5CF6) : Colors.white38)),
      ),
    );
  }

  // ═══════════════════════════════════════════
  //  SOURCE EDITOR
  // ═══════════════════════════════════════════
  Widget _buildSourceEditor() {
    return GlassCard(
      padding: const EdgeInsets.all(0),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.02),
              border: Border(bottom: BorderSide(color: Colors.white.withOpacity(0.04))),
            ),
            child: Row(
              children: [
                const Icon(Icons.code, size: 14, color: Colors.white38),
                const SizedBox(width: 8),
                const Text('Source Contract', style: TextStyle(fontSize: 12, color: Colors.white54, fontWeight: FontWeight.w600)),
                if (_sourceChainDisplay != null) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Color(_sourceChainDisplay!.colorValue).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '${_sourceChainDisplay!.icon} ${_sourceChainDisplay!.language.toUpperCase()}',
                      style: TextStyle(fontSize: 9, color: Color(_sourceChainDisplay!.colorValue), fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
                const Spacer(),
                if (_sourceCodeCtrl.text.isNotEmpty)
                  GestureDetector(
                    onTap: () {
                      _sourceCodeCtrl.clear();
                      setState(() {
                        _detection = null;
                        _result = null;
                      });
                    },
                    child: Row(
                      children: [
                        Icon(Icons.restart_alt, size: 12, color: Colors.white.withOpacity(0.3)),
                        const SizedBox(width: 4),
                        Text('Clear', style: TextStyle(fontSize: 10, color: Colors.white.withOpacity(0.3))),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          Container(
            height: 200,
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _sourceCodeCtrl,
              maxLines: null,
              expands: true,
              style: const TextStyle(fontFamily: 'JetBrains Mono', fontSize: 11, color: Colors.white70, height: 1.5),
              decoration: const InputDecoration(
                border: InputBorder.none,
                hintText: '// Paste your smart contract here...\n// Supports: Solidity, Rust, Move, Cairo, TEAL, ink!, FunC, Plutus\n// Source chain is auto-detected!',
                hintStyle: TextStyle(color: Colors.white12, fontSize: 11),
              ),
              onChanged: _handleCodeChange,
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════
  //  MIGRATE BUTTON
  // ═══════════════════════════════════════════
  Widget _buildMigrateButton() {
    return GestureDetector(
      onTap: _canMigrate ? _handleMigrate : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          gradient: _canMigrate
              ? const LinearGradient(colors: [Color(0xFF8B5CF6), Color(0xFF06B6D4)])
              : null,
          color: _canMigrate ? null : Colors.white.withOpacity(0.04),
          borderRadius: BorderRadius.circular(14),
          boxShadow: _canMigrate
              ? [BoxShadow(color: const Color(0xFF8B5CF6).withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 4))]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _isProcessing ? Icons.hourglass_top : Icons.swap_horiz,
              size: 22,
              color: _canMigrate ? Colors.white : Colors.white24,
            ),
            const SizedBox(width: 8),
            Text(
              _isProcessing ? 'Migrating...' : 'Migrate Contract',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: _canMigrate ? Colors.white : Colors.white24),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════
  //  TARGET EDITOR / RESULT
  // ═══════════════════════════════════════════
  Widget _buildTargetEditor() {
    return GlassCard(
      padding: const EdgeInsets.all(0),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.02),
              border: Border(bottom: BorderSide(color: Colors.white.withOpacity(0.04))),
            ),
            child: Row(
              children: [
                const Icon(Icons.auto_awesome, size: 14, color: Color(0xFF8B5CF6)),
                const SizedBox(width: 8),
                const Text('Migrated Contract', style: TextStyle(fontSize: 12, color: Colors.white54, fontWeight: FontWeight.w600)),
                if (_targetChain != null) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Color(_targetChain!.colorValue).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '${_targetChain!.icon} ${_targetChain!.language.toUpperCase()}',
                      style: TextStyle(fontSize: 9, color: Color(_targetChain!.colorValue), fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
                const Spacer(),
                if (_result?.migratedCode != null && _result!.migratedCode.isNotEmpty) ...[
                  GestureDetector(
                    onTap: () => _copyToClipboard(_result!.migratedCode),
                    child: Row(
                      children: [
                        Icon(_copied ? Icons.check : Icons.copy, size: 12, color: Colors.white.withOpacity(0.3)),
                        const SizedBox(width: 4),
                        Text(_copied ? 'Copied!' : 'Copy', style: TextStyle(fontSize: 10, color: Colors.white.withOpacity(0.3))),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (_result?.migratedCode != null && _result!.migratedCode.isNotEmpty)
            Container(
              height: 220,
              padding: const EdgeInsets.all(12),
              child: SingleChildScrollView(
                child: SelectableText(
                  _result!.migratedCode,
                  style: const TextStyle(fontFamily: 'JetBrains Mono', fontSize: 11, color: Colors.white70, height: 1.5),
                ),
              ),
            )
          else
            SizedBox(
              height: 120,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('🔄', style: TextStyle(fontSize: 28, color: Colors.white.withOpacity(0.1))),
                    const SizedBox(height: 8),
                    Text('Migrated code will appear here', style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(0.15))),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════
  //  PROCESSING OVERLAY
  // ═══════════════════════════════════════════
  Widget _buildProcessingOverlay() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _pulseCtrl,
            builder: (_, child) => Transform.scale(scale: 1 + _pulseCtrl.value * 0.08, child: child),
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(colors: [Color(0xFF8B5CF6), Color(0xFF06B6D4)]),
                boxShadow: [BoxShadow(color: const Color(0xFF8B5CF6).withOpacity(0.3), blurRadius: 30)],
              ),
              child: const Center(child: Icon(Icons.swap_horiz, size: 36, color: Colors.white)),
            ),
          ),
          const SizedBox(height: 24),
          Text(_processingMessage, style: const TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.w500)),
          const SizedBox(height: 20),
          // Mini pipeline
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: _buildPipeline(),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════
  //  STATS GRID
  // ═══════════════════════════════════════════
  Widget _buildStatsGrid() {
    final stats = _result!.stats;
    final items = [
      _StatItem('Confidence', '${stats.confidenceScore}%', const Color(0xFF8B5CF6)),
      _StatItem('Preserved', '${stats.featuresPreserved}', const Color(0xFF22C55E)),
      _StatItem('Adapted', '${stats.featuresAdapted}', const Color(0xFF3B82F6)),
      _StatItem('Unsupported', '${stats.featuresUnsupported}', const Color(0xFFEF4444)),
      _StatItem('AI Iterations', '${stats.aiIterations}', const Color(0xFFF97316)),
      _StatItem('Time', '${(stats.migrationTime / 1000).toStringAsFixed(1)}s', const Color(0xFF06B6D4)),
      _StatItem('Lines', '${stats.sourceLinesOfCode} → ${stats.targetLinesOfCode}', Colors.white54),
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: items.map((item) => Container(
        width: (MediaQuery.of(context).size.width - 56) / 3,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: item.color.withOpacity(0.05),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: item.color.withOpacity(0.1)),
        ),
        child: Column(
          children: [
            Text(item.value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: item.color)),
            const SizedBox(height: 2),
            Text(item.label, style: TextStyle(fontSize: 8, color: Colors.white.withOpacity(0.3), fontWeight: FontWeight.w600)),
          ],
        ),
      )).toList(),
    );
  }

  // ═══════════════════════════════════════════
  //  TABS
  // ═══════════════════════════════════════════
  Widget _buildTabs() {
    final tabs = [
      _TabItem(Icons.code, 'Code', 0),
      _TabItem(Icons.compare, 'Compatibility', 1),
      _TabItem(Icons.info_outline, 'Notes', 2),
      if (_result?.testCode != null) _TabItem(Icons.science, 'Tests', 3),
    ];

    return Row(
      children: tabs.map((tab) {
        final isActive = _activeTab == tab.index;
        return Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _activeTab = tab.index),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 10),
              margin: const EdgeInsets.only(right: 4),
              decoration: BoxDecoration(
                color: isActive ? const Color(0xFF8B5CF6).withOpacity(0.12) : Colors.white.withOpacity(0.02),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: isActive ? const Color(0xFF8B5CF6).withOpacity(0.3) : Colors.transparent),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(tab.icon, size: 13, color: isActive ? const Color(0xFF8B5CF6) : Colors.white30),
                  const SizedBox(width: 4),
                  Text(tab.label, style: TextStyle(fontSize: 10, fontWeight: isActive ? FontWeight.w700 : FontWeight.w400, color: isActive ? const Color(0xFF8B5CF6) : Colors.white30)),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  // ═══════════════════════════════════════════
  //  TAB CONTENT
  // ═══════════════════════════════════════════
  Widget _buildTabContent() {
    if (_activeTab == 0) {
      return Container(
        padding: const EdgeInsets.all(12),
        child: Text(
          '↑ The migrated code is shown in the panel above. Use the tabs to explore compatibility and migration notes.',
          style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(0.3)),
          textAlign: TextAlign.center,
        ),
      );
    }

    if (_activeTab == 1) return _buildCompatibilityTab();
    if (_activeTab == 2) return _buildNotesTab();
    if (_activeTab == 3) return _buildTestsTab();
    return const SizedBox.shrink();
  }

  Widget _buildCompatibilityTab() {
    final compat = _result!.compatibility;
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              const Icon(Icons.compare, size: 16, color: Color(0xFF8B5CF6)),
              const SizedBox(width: 8),
              const Text('Compatibility Analysis', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: Colors.white)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _scoreColor(compat.overallScore).withOpacity(0.15),
                  border: Border.all(color: _scoreColor(compat.overallScore).withOpacity(0.4)),
                ),
                child: Text('${compat.overallScore}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: _scoreColor(compat.overallScore))),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFF8B5CF6).withOpacity(0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(compat.feasibility.toUpperCase(), style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: Color(0xFF8B5CF6))),
          ),
          if (compat.estimatedEffort.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(compat.estimatedEffort, style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(0.4))),
          ],

          // Feature Mapping
          if (compat.featureMapping.isNotEmpty) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(Icons.bolt, size: 14, color: Colors.amber),
                const SizedBox(width: 6),
                const Text('Feature Mapping', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: Colors.white)),
              ],
            ),
            const SizedBox(height: 8),
            ...compat.featureMapping.map((f) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  _statusDot(f.status),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(f.sourceFeature, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white70)),
                        if (f.targetEquivalent != null)
                          Text('→ ${f.targetEquivalent}', style: TextStyle(fontSize: 10, color: Colors.white.withOpacity(0.4))),
                        if (f.notes.isNotEmpty)
                          Text(f.notes, style: TextStyle(fontSize: 9, color: Colors.white.withOpacity(0.3))),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: _statusColor(f.status).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(f.status, style: TextStyle(fontSize: 8, fontWeight: FontWeight.w700, color: _statusColor(f.status))),
                  ),
                ],
              ),
            )),
          ],

          // Breaking Changes
          if (compat.breakingChanges.isNotEmpty) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(Icons.warning_amber, size: 14, color: Color(0xFFEF4444)),
                const SizedBox(width: 6),
                const Text('Breaking Changes', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: Colors.white)),
              ],
            ),
            const SizedBox(height: 8),
            ...compat.breakingChanges.map((b) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _sevColor(b.severity).withOpacity(0.05),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _sevColor(b.severity).withOpacity(0.15)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(b.feature, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white)),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(color: _sevColor(b.severity).withOpacity(0.15), borderRadius: BorderRadius.circular(4)),
                        child: Text(b.severity.toUpperCase(), style: TextStyle(fontSize: 7, fontWeight: FontWeight.w700, color: _sevColor(b.severity))),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(b.reason, style: TextStyle(fontSize: 10, color: Colors.white.withOpacity(0.5))),
                  const SizedBox(height: 4),
                  Text('💡 ${b.suggestedFix}', style: const TextStyle(fontSize: 10, color: Color(0xFF22C55E))),
                ],
              ),
            )),
          ],

          // Warnings
          if (compat.warnings.isNotEmpty) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(Icons.shield, size: 14, color: Colors.amber),
                const SizedBox(width: 6),
                const Text('Warnings', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: Colors.white)),
              ],
            ),
            const SizedBox(height: 8),
            ...compat.warnings.map((w) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.warning_amber, size: 12, color: Color(0xFFEAB308)),
                  const SizedBox(width: 8),
                  Expanded(child: Text(w.message, style: TextStyle(fontSize: 10, color: Colors.white.withOpacity(0.5)))),
                ],
              ),
            )),
          ],

          // Recommendations
          if (compat.recommendations.isNotEmpty) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(Icons.lightbulb_outline, size: 14, color: Color(0xFF22C55E)),
                const SizedBox(width: 6),
                const Text('Recommendations', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: Colors.white)),
              ],
            ),
            const SizedBox(height: 8),
            ...compat.recommendations.map((r) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.check_circle, size: 12, color: Color(0xFF22C55E)),
                  const SizedBox(width: 8),
                  Expanded(child: Text(r, style: TextStyle(fontSize: 10, color: Colors.white.withOpacity(0.5)))),
                ],
              ),
            )),
          ],
        ],
      ),
    );
  }

  Widget _buildNotesTab() {
    final notes = _result!.migrationNotes;
    if (notes.isEmpty) {
      return Center(child: Text('No migration notes', style: TextStyle(color: Colors.white.withOpacity(0.3))));
    }
    return Column(
      children: notes.map((note) {
        final isWarning = note.type == 'warning';
        final isManual = note.type == 'manual-review';
        final noteColor = isWarning
            ? const Color(0xFFEAB308)
            : isManual
                ? const Color(0xFFF97316)
                : note.type == 'change'
                    ? const Color(0xFF8B5CF6)
                    : const Color(0xFF3B82F6);
        final noteIcon = isWarning
            ? Icons.warning_amber
            : isManual
                ? Icons.visibility
                : note.type == 'change'
                    ? Icons.compare
                    : Icons.info_outline;

        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: noteColor.withOpacity(0.05),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: noteColor.withOpacity(0.15)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(noteIcon, size: 14, color: noteColor),
              const SizedBox(width: 8),
              Expanded(
                child: RichText(
                  text: TextSpan(
                    children: [
                      TextSpan(text: '[${note.section}] ', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: noteColor)),
                      TextSpan(text: note.message, style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(0.6))),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildTestsTab() {
    final testCode = _result?.testCode;
    if (testCode == null || testCode.isEmpty) {
      return Center(child: Text('No tests generated', style: TextStyle(color: Colors.white.withOpacity(0.3))));
    }
    return GlassCard(
      padding: const EdgeInsets.all(0),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.02),
              border: Border(bottom: BorderSide(color: Colors.white.withOpacity(0.04))),
            ),
            child: Row(
              children: [
                const Icon(Icons.science, size: 14, color: Color(0xFF22C55E)),
                const SizedBox(width: 8),
                const Text('Generated Tests', style: TextStyle(fontSize: 12, color: Colors.white54, fontWeight: FontWeight.w600)),
                const Spacer(),
                GestureDetector(
                  onTap: () => _copyToClipboard(testCode),
                  child: Row(
                    children: [
                      Icon(_copied ? Icons.check : Icons.copy, size: 12, color: Colors.white.withOpacity(0.3)),
                      const SizedBox(width: 4),
                      Text('Copy', style: TextStyle(fontSize: 10, color: Colors.white.withOpacity(0.3))),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            constraints: const BoxConstraints(maxHeight: 300),
            padding: const EdgeInsets.all(12),
            child: SingleChildScrollView(
              child: SelectableText(
                testCode,
                style: const TextStyle(fontFamily: 'JetBrains Mono', fontSize: 11, color: Colors.white70, height: 1.5),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════
  //  DEPLOY SECTION
  // ═══════════════════════════════════════════
  Widget _buildDeploySection() {
    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFF8B5CF6), Color(0xFF06B6D4)]),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.rocket_launch, size: 18, color: Colors.white),
              ),
              const SizedBox(width: 12),
              const Text(
                'Post-Migration Deployment',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (_deployInfo != null) ...[
            // Deploy type badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: _deployInfo!.canDeployDirectly
                    ? const Color(0xFF22C55E).withOpacity(0.1)
                    : const Color(0xFF8B5CF6).withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: _deployInfo!.canDeployDirectly
                      ? const Color(0xFF22C55E).withOpacity(0.25)
                      : const Color(0xFF8B5CF6).withOpacity(0.25),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _deployInfo!.canDeployDirectly ? Icons.check_circle : Icons.menu_book,
                    size: 14,
                    color: _deployInfo!.canDeployDirectly ? const Color(0xFF22C55E) : const Color(0xFFA78BFA),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _deployInfo!.canDeployDirectly ? 'Direct Deployment (EVM)' : 'Guided Deployment (Non-EVM)',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _deployInfo!.canDeployDirectly ? const Color(0xFF22C55E) : const Color(0xFFA78BFA),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // Reason
            Text(
              _deployInfo!.reason,
              style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.5), height: 1.5),
            ),
            const SizedBox(height: 16),

            // EVM: Direct deploy
            if (_deployInfo!.canDeployDirectly) ...[
              if (_deployInfo!.availableTestnets.isNotEmpty) ...[
                Text('Network', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white.withOpacity(0.5), letterSpacing: 0.5)),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.04),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white.withOpacity(0.1)),
                  ),
                  child: DropdownButton<String>(
                    value: _selectedNetwork.isNotEmpty ? _selectedNetwork : null,
                    isExpanded: true,
                    dropdownColor: const Color(0xFF1A1A2E),
                    underline: const SizedBox(),
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                    items: _deployInfo!.availableTestnets.map((net) {
                      return DropdownMenuItem(value: net.id, child: Text(net.name));
                    }).toList(),
                    onChanged: (val) => setState(() => _selectedNetwork = val ?? ''),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Deploy button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isDeploying ? null : _handleDeploy,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    backgroundColor: const Color(0xFF8B5CF6),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _isDeploying
                      ? const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
                            SizedBox(width: 10),
                            Text('Deploying...', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                          ],
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.rocket_launch, size: 16, color: Colors.white),
                            const SizedBox(width: 8),
                            Text(
                              'Deploy to ${_deployInfo?.availableTestnets.where((n) => n.id == _selectedNetwork).firstOrNull?.name ?? _selectedNetwork}',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14),
                            ),
                          ],
                        ),
                ),
              ),
            ],

            // Non-EVM: guided instructions
            if (!_deployInfo!.canDeployDirectly) ...[
              if (_deployInfo!.requiredTools.isNotEmpty) ...[
                Row(
                  children: [
                    Icon(Icons.terminal, size: 14, color: Colors.white.withOpacity(0.7)),
                    const SizedBox(width: 6),
                    Text('Required Tools', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white.withOpacity(0.7))),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: _deployInfo!.requiredTools.map((tool) {
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF8B5CF6).withOpacity(0.08),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFF8B5CF6).withOpacity(0.2)),
                      ),
                      child: Text(tool, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFFA78BFA), fontFamily: 'JetBrains Mono')),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
              ],

              if (_deployInfo!.instructions.isNotEmpty) ...[
                Row(
                  children: [
                    Icon(Icons.menu_book, size: 14, color: Colors.white.withOpacity(0.7)),
                    const SizedBox(width: 6),
                    Text('Deployment Steps', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white.withOpacity(0.7))),
                  ],
                ),
                const SizedBox(height: 8),
                ...List.generate(_deployInfo!.instructions.length, (i) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${i + 1}. ', style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(0.5), fontWeight: FontWeight.w600)),
                        Expanded(
                          child: Text(
                            _deployInfo!.instructions[i],
                            style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(0.6), fontFamily: 'JetBrains Mono', height: 1.5),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 12),
              ],

              if (_deployInfo!.documentationUrl.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF06B6D4).withOpacity(0.08),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFF06B6D4).withOpacity(0.2)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.open_in_new, size: 13, color: Color(0xFF06B6D4)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Official Documentation',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF06B6D4)),
                        ),
                      ),
                    ],
                  ),
                ),
            ],

            // Deploy Result
            if (_deployResult != null) ...[
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _deployResult!.deployed
                      ? const Color(0xFF22C55E).withOpacity(0.06)
                      : const Color(0xFF8B5CF6).withOpacity(0.06),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _deployResult!.deployed
                        ? const Color(0xFF22C55E).withOpacity(0.2)
                        : const Color(0xFF8B5CF6).withOpacity(0.2),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          _deployResult!.deployed ? Icons.check_circle : Icons.info_outline,
                          size: 16,
                          color: _deployResult!.deployed ? const Color(0xFF22C55E) : const Color(0xFFA78BFA),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _deployResult!.deployed ? 'Contract Deployed!' : 'Deployment Guide Generated',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: _deployResult!.deployed ? const Color(0xFF22C55E) : const Color(0xFFA78BFA),
                          ),
                        ),
                      ],
                    ),
                    if (_deployResult!.deployed) ...[
                      const SizedBox(height: 12),
                      _deployResultRow('Address', _deployResult!.contractAddress ?? ''),
                      if (_deployResult!.transactionHash != null)
                        _deployResultRow('Tx Hash', _deployResult!.transactionHash!),
                      if (_deployResult!.network != null)
                        _deployResultRow('Network', _deployResult!.network!),
                    ],
                    if (!_deployResult!.deployed && _deployResult!.deploymentGuide != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.3),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white.withOpacity(0.06)),
                        ),
                        child: SelectableText(
                          _deployResult!.deploymentGuide!,
                          style: TextStyle(fontFamily: 'JetBrains Mono', fontSize: 10, color: Colors.white.withOpacity(0.7), height: 1.5),
                        ),
                      ),
                      const SizedBox(height: 8),
                      GestureDetector(
                        onTap: () => _copyToClipboard(_deployResult!.deploymentGuide!),
                        child: Row(
                          children: [
                            Icon(Icons.copy, size: 12, color: Colors.white.withOpacity(0.3)),
                            const SizedBox(width: 4),
                            Text('Copy Guide', style: TextStyle(fontSize: 10, color: Colors.white.withOpacity(0.3))),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ] else ...[
            // Loading state
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white.withOpacity(0.4))),
                    const SizedBox(width: 12),
                    Text('Loading deployment info...', style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.4))),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _deployResultRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Colors.white.withOpacity(0.4), letterSpacing: 0.5)),
          const SizedBox(height: 2),
          SelectableText(
            value,
            style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.8), fontFamily: 'JetBrains Mono'),
          ),
        ],
      ),
    );
  }

  Widget _statusDot(String status) {
    return Container(
      width: 6,
      height: 6,
      decoration: BoxDecoration(shape: BoxShape.circle, color: _statusColor(status)),
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'direct': return const Color(0xFF22C55E);
      case 'adapted': return const Color(0xFF3B82F6);
      case 'workaround': return const Color(0xFFEAB308);
      case 'unsupported': return const Color(0xFFEF4444);
      default: return Colors.white38;
    }
  }
}

class _StatItem {
  final String label;
  final String value;
  final Color color;
  const _StatItem(this.label, this.value, this.color);
}

class _TabItem {
  final IconData icon;
  final String label;
  final int index;
  const _TabItem(this.icon, this.label, this.index);
}
