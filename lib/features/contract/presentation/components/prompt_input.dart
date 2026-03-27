import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:promptchain_mobile/theme/app_theme.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:promptchain_mobile/models/analysis_response_model.dart';
import 'package:promptchain_mobile/models/budget_guard_model.dart';
import 'package:promptchain_mobile/services/api_service.dart';
import 'package:promptchain_mobile/widgets/budget_guard_panel.dart';

// Quick-start suggestions (matches web PromptInput.tsx)
const _suggestions = [
  'Create an ERC20 token with a fixed supply of 1 million',
  'Build a DAO governance contract with voting',
  'Deploy an NFT collection with royalties',
  'Create a staking pool with reward distribution',
];

class PromptInput extends StatefulWidget {
  final Function(String prompt, {String? modifiedSummary, int? budget, String? executionMode}) onSubmit;
  final Function(String)? onAnalyze;
  final Function(String, String)? onReanalyze;
  final AnalysisResponse? analysisResult;
  final bool isAnalyzing;
  final bool isGenerating;
  final bool isExpertMode;
  final void Function(CostEstimation)? onCostEstimated;
  final ({int coinsUsed, int totalBudget, String mode})? generationCost;
  
  const PromptInput({
    super.key,
    required this.onSubmit,
    this.onAnalyze,
    this.onReanalyze,
    this.analysisResult,
    this.isAnalyzing = false,
    this.isGenerating = false,
    this.isExpertMode = true,
    this.onCostEstimated,
    this.generationCost,
  });

  @override
  State<PromptInput> createState() => _PromptInputState();
}

class _PromptInputState extends State<PromptInput> {
  final TextEditingController _controller = TextEditingController();
  
  // AI Summary Editor states
  bool _editingSummary = false;
  late TextEditingController _summaryController;

  // Budget Guard states
  CostEstimation? _costEstimation;
  bool _isEstimating = false;

  @override
  void initState() {
    super.initState();
    _summaryController = TextEditingController();
    _syncSummaryWithAnalysis();
  }

  @override
  void didUpdateWidget(PromptInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncSummaryWithAnalysis();
  }

  void _syncSummaryWithAnalysis() {
    if (widget.analysisResult != null) {
      _summaryController.text = widget.analysisResult!.summary;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _summaryController.dispose();
    super.dispose();
  }

  void _validate() {
    if (_controller.text.trim().isEmpty) return;
    if (widget.onAnalyze != null) {
      widget.onAnalyze!(_controller.text);
    }
    // Run cost estimation in parallel (matches web PromptInput.tsx handleValidate)
    _estimateCost(_controller.text);
  }

  Future<void> _estimateCost(String prompt) async {
    setState(() => _isEstimating = true);
    try {
      final result = await ApiService().estimateCost(prompt);
      if (!mounted) return;
      final estimation = CostEstimation.fromJson(result['estimation'] as Map<String, dynamic>? ?? result);
      setState(() => _costEstimation = estimation);
      widget.onCostEstimated?.call(estimation);
    } catch (_) {
      // Local fallback: simple heuristic (matches web estimateCostLocal)
      final words = prompt.split(RegExp(r'\s+')).length;
      final base = words > 50 ? 25 : words > 20 ? 15 : 8;
      final fallback = CostEstimation(
        estimatedMin: base,
        estimatedMax: (base * 2.5).round(),
        complexity: words > 50 ? ComplexityLevel.complex : words > 20 ? ComplexityLevel.medium : ComplexityLevel.simple,
        featureScores: [],
        totalFeatureScore: 0,
        confidencePercent: 40,
        suggestedBudget: (base * 1.5).round(),
        estimatedAt: DateTime.now().toIso8601String(),
      );
      if (!mounted) return;
      setState(() => _costEstimation = fallback);
      widget.onCostEstimated?.call(fallback);
    } finally {
      if (mounted) setState(() => _isEstimating = false);
    }
  }

  void _handleDoneEditing() {
    if (widget.onReanalyze != null) {
      widget.onReanalyze!(_controller.text, _summaryController.text);
    }
    setState(() => _editingSummary = false);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Quick Suggestions (only when no analysis yet) ──
        if (widget.analysisResult == null && !widget.isAnalyzing) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _suggestions.map((s) => GestureDetector(
              onTap: () {
                _controller.text = s;
                setState(() {});
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(LucideIcons.lightbulb, size: 12, color: AppTheme.neonCyan.withValues(alpha: 0.7)),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        s,
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 11),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            )).toList(),
          ),
          const SizedBox(height: 12),
        ],

        // ── Input section ──
        Container(
          height: 150,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.cardSurface.withOpacity(0.5),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.glassBorder),
          ),
          child: Column(
            children: [
              Expanded(
                child: TextField(
                  onChanged: (_) => setState(() {}),
                  controller: _controller,
                  maxLines: null,
                  maxLength: 500,
                  enabled: !widget.isAnalyzing && !widget.isGenerating,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: 'Describe your smart contract (e.g. Create a DAO token...)',
                    hintStyle: TextStyle(color: Colors.white30),
                    border: InputBorder.none,
                    counterText: '', // hide default counter
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${_controller.text.length}/500',
                    style: TextStyle(
                      color: _controller.text.length > 450
                          ? Colors.amber
                          : Colors.white30,
                      fontSize: 12,
                    ),
                  ),
                  if (widget.analysisResult != null)
                    Row(
                      children: [
                        const Icon(LucideIcons.checkCircle, color: AppTheme.neonGreen, size: 14),
                        const SizedBox(width: 4),
                        Text(
                          '${widget.analysisResult!.confidenceScore}% Confidence',
                          style: const TextStyle(color: AppTheme.neonGreen, fontSize: 12),
                        ),
                      ],
                    ).animate().fadeIn(),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // ── Analyzing Indicator ──
        if (widget.isAnalyzing) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.neonCyan.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.neonCyan.withValues(alpha: 0.15)),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 18, height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppTheme.neonCyan,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'AI is analyzing your intent...',
                  style: TextStyle(color: AppTheme.neonCyan, fontSize: 13),
                ).animate(onPlay: (c) => c.repeat()).shimmer(duration: 1500.ms, color: Colors.white24),
              ],
            ),
          ).animate().fadeIn(),
          const SizedBox(height: 12),
        ],
        
        // ── Analysis result with editable summary ──
        if (widget.analysisResult != null) ...[
          // ── Clarification Box ──
          if (widget.analysisResult!.clarification != null && 
              widget.analysisResult!.clarification!.isNotEmpty &&
              widget.analysisResult!.clarification != 'null') ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: widget.analysisResult!.isValid
                    ? Colors.blue.withValues(alpha: 0.08)
                    : Colors.amber.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: widget.analysisResult!.isValid
                      ? Colors.blue.withValues(alpha: 0.2)
                      : Colors.amber.withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    LucideIcons.alertCircle, size: 16,
                    color: widget.analysisResult!.isValid ? Colors.blue.shade300 : Colors.amber.shade300,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.analysisResult!.clarification!,
                      style: TextStyle(
                        color: widget.analysisResult!.isValid 
                            ? Colors.blue.shade200 
                            : Colors.amber.shade200,
                        fontSize: 13, height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn(),
            const SizedBox(height: 12),
          ],

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.neonCyan.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.neonCyan.withValues(alpha: 0.2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header with Edit button
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'AI SUMMARY',
                      style: TextStyle(
                        color: AppTheme.neonCyan,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: () {
                        if (_editingSummary) {
                          _handleDoneEditing();
                        } else {
                          setState(() => _editingSummary = true);
                        }
                      },
                      icon: Icon(
                        _editingSummary ? LucideIcons.check : LucideIcons.edit2,
                        size: 14,
                      ),
                      label: Text(_editingSummary ? 'Done' : 'Edit'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.neonCyan.withValues(alpha: 0.1),
                        foregroundColor: AppTheme.neonCyan,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                          side: BorderSide(
                            color: AppTheme.neonCyan.withValues(alpha: 0.3),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                
                // Summary display or edit
                if (_editingSummary)
                  TextField(
                    controller: _summaryController,
                    maxLines: 4,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: AppTheme.neonCyan),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: AppTheme.neonCyan.withValues(alpha: 0.3)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: AppTheme.neonCyan),
                      ),
                    ),
                  )
                else
                  Text(
                    _summaryController.text,
                    style: const TextStyle(color: Colors.white70, fontSize: 14, height: 1.6),
                  ),
                const SizedBox(height: 12),
                
                // Detected type and features
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Detected Type',
                          style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 12),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.analysisResult!.detectedType,
                          style: const TextStyle(
                            color: AppTheme.neonCyan,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    Expanded(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: widget.analysisResult!.features
                            .map((f) => Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: AppTheme.neonCyan.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: AppTheme.neonCyan.withValues(alpha: 0.3)),
                              ),
                              child: Text(f, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                            ))
                            .toList(),
                      ),
                    ),
                  ],
                ),

                // ── Parameters Preview (matches web PromptInput.tsx) ──
                if (widget.analysisResult!.parameters.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Divider(color: Colors.white.withValues(alpha: 0.06)),
                  const SizedBox(height: 8),
                  Text(
                    'DETECTED PARAMETERS',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.5),
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: widget.analysisResult!.parameters.entries.map((e) {
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.04),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${e.key}: ',
                              style: const TextStyle(
                                fontFamily: 'Courier',
                                color: Color(0xFF06b6d4),
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '${e.value}',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.8),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ],

                // ── Suggestions Section (green) ──
                if (widget.analysisResult!.suggestions.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Divider(color: Colors.white.withValues(alpha: 0.06)),
                  const SizedBox(height: 8),
                  Text(
                    'SUGGESTIONS',
                    style: TextStyle(
                      color: Colors.green.shade300,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...widget.analysisResult!.suggestions.map((s) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(LucideIcons.lightbulb, size: 14, color: Colors.green.shade300),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            s,
                            style: TextStyle(color: Colors.green.shade200, fontSize: 12, height: 1.4),
                          ),
                        ),
                      ],
                    ),
                  )),
                ],

                // ── Risks Section (red) ──
                if (widget.analysisResult!.risks.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Divider(color: Colors.white.withValues(alpha: 0.06)),
                  const SizedBox(height: 8),
                  Text(
                    'POTENTIAL RISKS',
                    style: TextStyle(
                      color: Colors.red.shade300,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...widget.analysisResult!.risks.map((r) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(LucideIcons.shieldAlert, size: 14, color: Colors.red.shade300),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            r,
                            style: TextStyle(color: Colors.red.shade200, fontSize: 12, height: 1.4),
                          ),
                        ),
                      ],
                    ),
                  )),
                ],

                // ── Advice Section (blue) ──
                if (widget.analysisResult!.advice.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Divider(color: Colors.white.withValues(alpha: 0.06)),
                  const SizedBox(height: 8),
                  Text(
                    'ADVICE',
                    style: TextStyle(
                      color: Colors.blue.shade300,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...widget.analysisResult!.advice.map((a) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(LucideIcons.info, size: 14, color: Colors.blue.shade300),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            a,
                            style: TextStyle(color: Colors.blue.shade200, fontSize: 12, height: 1.4),
                          ),
                        ),
                      ],
                    ),
                  )),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),

          // ── Cost Estimation Loading ──
          if (_isEstimating) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFA78BFA).withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFA78BFA).withValues(alpha: 0.15)),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 16, height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: const Color(0xFFA78BFA),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Estimating cost...',
                    style: TextStyle(color: const Color(0xFFA78BFA), fontSize: 12),
                  ).animate(onPlay: (c) => c.repeat()).shimmer(duration: 1500.ms, color: Colors.white24),
                ],
              ),
            ).animate().fadeIn(),
            const SizedBox(height: 12),
          ],

          // ── Budget Guard Panel (after analysis, before confirm) ──
          if (_costEstimation != null && widget.analysisResult != null && widget.analysisResult!.isValid) ...[
            BudgetGuardPanel(
              estimation: _costEstimation!,
              complexity: _analysisComplexity,
              isGenerating: widget.isGenerating,
              onConfirm: (budget, mode) {
                widget.onSubmit(
                  _controller.text,
                  modifiedSummary: _summaryController.text != widget.analysisResult!.summary
                      ? _summaryController.text
                      : null,
                  budget: budget,
                  executionMode: mode,
                );
              },
            ).animate().fadeIn().slideY(begin: 0.1),
            const SizedBox(height: 12),
          ],

          // ── Generation Cost Receipt ──
          if (widget.generationCost != null) ...[
            _buildCostReceipt(),
            const SizedBox(height: 12),
          ],
        ],
        
        // ── Action buttons ──
        // Simple mode: direct Generate button (no Analyze step needed)
        if (!widget.isExpertMode)
          Container(
            width: double.infinity,
            height: 56,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: widget.isGenerating || _controller.text.isEmpty
                  ? LinearGradient(colors: [Colors.grey.shade800, Colors.grey.shade900])
                  : AppTheme.primaryGradient,
              boxShadow: [
                if (!widget.isGenerating && _controller.text.isNotEmpty)
                  BoxShadow(
                    color: AppTheme.neonCyan.withOpacity(0.3),
                    blurRadius: 15,
                    offset: const Offset(0, 4),
                  ),
              ],
            ),
            child: ElevatedButton(
              onPressed: widget.isGenerating || _controller.text.isEmpty
                  ? null
                  : () => widget.onSubmit(_controller.text),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: widget.isGenerating
                  ? const SizedBox(
                      width: 24, height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(LucideIcons.sparkles, size: 20, color: Colors.black),
                        const SizedBox(width: 8),
                        const Text(
                          'Generate Contract',
                          style: TextStyle(
                            color: Colors.black,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
            ),
          ).animate().fadeIn().slideY(begin: 0.2, end: 0)
        // Expert mode: Analyze first, then Confirm & Generate
        // (only show this button if NO cost estimation — budget guard panel has its own confirm)
        else if (widget.analysisResult != null && widget.analysisResult!.isValid && _costEstimation == null)
          Container(
            width: double.infinity,
            height: 56,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: widget.isGenerating
                  ? LinearGradient(colors: [Colors.grey.shade800, Colors.grey.shade900])
                  : AppTheme.primaryGradient,
              boxShadow: [
                if (!widget.isGenerating)
                  BoxShadow(
                    color: AppTheme.neonCyan.withOpacity(0.3),
                    blurRadius: 15,
                    offset: const Offset(0, 4),
                  ),
              ],
            ),
            child: ElevatedButton(
              onPressed: widget.isGenerating
                  ? null
                  : () => widget.onSubmit(
                      _controller.text,
                      modifiedSummary: _summaryController.text != widget.analysisResult!.summary
                          ? _summaryController.text
                          : null,
                    ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: widget.isGenerating
                  ? const SizedBox(
                      width: 24, height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(LucideIcons.sparkles, size: 20, color: Colors.black),
                        const SizedBox(width: 8),
                        const Text(
                          'Confirm & Generate',
                          style: TextStyle(
                            color: Colors.black,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
            ),
          ).animate().fadeIn().slideY(begin: 0.2, end: 0)
        else if (!widget.isAnalyzing)
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _controller.text.isEmpty ? null : _validate,
              icon: const Icon(LucideIcons.scanLine, size: 16),
              label: const Text('Validate Intent'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white.withValues(alpha: 0.1),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
      ],
    );
  }

  String? get _analysisComplexity {
    if (widget.analysisResult == null) return null;
    final score = widget.analysisResult!.confidenceScore;
    if (score >= 80) return 'beginner';
    if (score >= 50) return 'intermediate';
    return 'advanced';
  }

  Widget _buildCostReceipt() {
    final cost = widget.generationCost!;
    final isOverBudget = cost.coinsUsed > cost.totalBudget;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isOverBudget
            ? const Color(0xFFf59e0b).withValues(alpha: 0.08)
            : const Color(0xFF10b981).withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isOverBudget
              ? const Color(0xFFf59e0b).withValues(alpha: 0.2)
              : const Color(0xFF10b981).withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isOverBudget ? LucideIcons.alertTriangle : LucideIcons.checkCircle,
            size: 18,
            color: isOverBudget ? const Color(0xFFf59e0b) : const Color(0xFF10b981),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Generation Cost',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isOverBudget ? const Color(0xFFf59e0b) : const Color(0xFF10b981),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${cost.coinsUsed} / ${cost.totalBudget} coins (${cost.mode})',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.white.withValues(alpha: 0.5),
                    fontFamily: 'JetBrains Mono',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn();
  }
}
