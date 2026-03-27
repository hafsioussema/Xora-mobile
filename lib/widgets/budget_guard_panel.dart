import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:promptchain_mobile/theme/app_theme.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:promptchain_mobile/models/budget_guard_model.dart';

/// Budget Guard Panel — matches the web's PromptInput budget control section.
/// Shows cost estimation, budget slider, execution mode toggle, risk/success indicators.
class BudgetGuardPanel extends StatefulWidget {
  final CostEstimation estimation;
  final String? complexity; // from analysis (beginner/intermediate/advanced)
  final bool isGenerating;
  final void Function(int budget, String mode) onConfirm;

  const BudgetGuardPanel({
    super.key,
    required this.estimation,
    this.complexity,
    this.isGenerating = false,
    required this.onConfirm,
  });

  @override
  State<BudgetGuardPanel> createState() => _BudgetGuardPanelState();
}

class _BudgetGuardPanelState extends State<BudgetGuardPanel> {
  late int _userBudget;
  String _executionMode = 'safe'; // 'safe' | 'unlimited'
  final TextEditingController _budgetController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _userBudget = widget.estimation.suggestedBudget;
    _budgetController.text = '$_userBudget';
  }

  @override
  void didUpdateWidget(BudgetGuardPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.estimation.suggestedBudget != widget.estimation.suggestedBudget) {
      _userBudget = widget.estimation.suggestedBudget;
      _budgetController.text = '$_userBudget';
    }
  }

  @override
  void dispose() {
    _budgetController.dispose();
    super.dispose();
  }

  // ── Computed values (matches web logic) ──
  double get _paddingPct {
    final c = widget.complexity ?? 'intermediate';
    if (c == 'beginner' || c == 'simple') return 0.10;
    if (c == 'advanced' || c == 'complex') return 0.35;
    return 0.20;
  }

  int get _padding {
    final range = widget.estimation.estimatedMax - widget.estimation.estimatedMin;
    final p = (range * _paddingPct + widget.estimation.estimatedMin * _paddingPct).round();
    return p < 3 ? 3 : p;
  }

  int get _allowedMin {
    final v = widget.estimation.estimatedMin - _padding;
    return v < 5 ? 5 : v;
  }

  int get _allowedMax => widget.estimation.estimatedMax + _padding;
  int get _sliderMax => (_allowedMax * 2.5).round();

  bool get _isTooLow => _userBudget < _allowedMin;
  bool get _isTooHigh => _userBudget > _allowedMax * 1.5;
  bool get _isInRange => !_isTooLow && !_isTooHigh;

  String get _risk {
    final midpoint = (widget.estimation.estimatedMin + widget.estimation.estimatedMax) / 2;
    final ratio = _userBudget / midpoint;
    if (ratio >= 1.3) return 'low';
    if (ratio >= 0.9) return 'medium';
    return 'high';
  }

  int get _successRate {
    if (_userBudget >= widget.estimation.estimatedMax * 1.2) return 98;
    if (_userBudget >= widget.estimation.estimatedMax) return 92;
    if (_userBudget >= widget.estimation.suggestedBudget) return 80;
    if (_userBudget >= widget.estimation.estimatedMin) return 60;
    if (_userBudget >= widget.estimation.estimatedMin * 0.7) return 30;
    return 10;
  }

  Color get _riskColor {
    switch (_risk) {
      case 'low':
        return const Color(0xFF10b981);
      case 'medium':
        return const Color(0xFFf59e0b);
      default:
        return const Color(0xFFef4444);
    }
  }

  bool get _canGenerate => _executionMode == 'unlimited' || !_isTooLow;

  void _setBudget(int value) {
    setState(() {
      _userBudget = value.clamp(1, _sliderMax);
      _budgetController.text = '$_userBudget';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Cost Estimation Header ──
        _buildEstimationHeader(),
        const SizedBox(height: 12),

        // ── Features Detected ──
        if (widget.estimation.featureScores.isNotEmpty) ...[
          _buildFeatureScores(),
          const SizedBox(height: 12),
        ],

        // ── Budget Control ──
        _buildBudgetControl(),
        const SizedBox(height: 12),

        // ── Execution Mode Toggle ──
        _buildExecutionModeToggle(),
        const SizedBox(height: 16),

        // ── Confirm Button ──
        _buildConfirmButton(),
      ],
    );
  }

  Widget _buildEstimationHeader() {
    final complexityLabel = widget.estimation.complexity.name;
    final complexityEmoji = complexityLabel == 'simple'
        ? '🟢'
        : complexityLabel == 'complex'
            ? '🔴'
            : '🟡';
    final complexityColor = complexityLabel == 'simple'
        ? const Color(0xFF10b981)
        : complexityLabel == 'complex'
            ? const Color(0xFFef4444)
            : const Color(0xFFf59e0b);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFA78BFA).withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFA78BFA).withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                '💰 COST ESTIMATION',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xCCA78BFA),
                  letterSpacing: 0.5,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: complexityColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '$complexityEmoji $complexityLabel',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: complexityColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _miniCard(
                '${widget.estimation.estimatedMin}',
                'Min',
                Colors.white.withValues(alpha: 0.5),
              ),
              const SizedBox(width: 8),
              _miniCard(
                '${widget.estimation.suggestedBudget}',
                'Suggested',
                const Color(0xFFA78BFA),
              ),
              const SizedBox(width: 8),
              _miniCard(
                '${widget.estimation.estimatedMax}',
                'Max',
                Colors.white.withValues(alpha: 0.5),
              ),
              const SizedBox(width: 8),
              _miniCard(
                '${widget.estimation.confidencePercent.round()}%',
                'Confidence',
                const Color(0xFF10b981),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniCard(String value, String label, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w700,
                fontSize: 14,
                fontFamily: 'JetBrains Mono',
              ),
            ),
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.35),
                fontSize: 9,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureScores() {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: widget.estimation.featureScores.map((f) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: f.detected
                ? const Color(0xFF10b981).withValues(alpha: 0.1)
                : Colors.white.withValues(alpha: 0.03),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: f.detected
                  ? const Color(0xFF10b981).withValues(alpha: 0.25)
                  : Colors.white.withValues(alpha: 0.06),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                f.detected ? '✓' : '·',
                style: TextStyle(
                  color: f.detected ? const Color(0xFF10b981) : Colors.white38,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                f.label,
                style: TextStyle(
                  color: f.detected ? Colors.white70 : Colors.white30,
                  fontSize: 10,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                '+${f.score.round()}',
                style: TextStyle(
                  color: f.detected
                      ? const Color(0xFFA78BFA)
                      : Colors.white.withValues(alpha: 0.2),
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'JetBrains Mono',
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildBudgetControl() {
    final borderColor = _isTooLow
        ? const Color(0xFFef4444).withValues(alpha: 0.25)
        : _isTooHigh
            ? const Color(0xFFf59e0b).withValues(alpha: 0.25)
            : const Color(0xFFA78BFA).withValues(alpha: 0.15);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFA78BFA).withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              const Text(
                '💰 Your Budget',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xCCA78BFA),
                  letterSpacing: 0.5,
                ),
              ),
              const Spacer(),
              Text(
                '$_allowedMin – $_allowedMax coins',
                style: TextStyle(
                  fontSize: 10,
                  color: Colors.white.withValues(alpha: 0.35),
                  fontFamily: 'JetBrains Mono',
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Input + quick presets
          Row(
            children: [
              SizedBox(
                width: 80,
                child: TextField(
                  controller: _budgetController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (v) {
                    final val = int.tryParse(v);
                    if (val != null) {
                      setState(() => _userBudget = val.clamp(1, _sliderMax));
                    }
                  },
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _isTooLow
                        ? const Color(0xFFef4444)
                        : _isTooHigh
                            ? const Color(0xFFf59e0b)
                            : const Color(0xFFA78BFA),
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'JetBrains Mono',
                  ),
                  decoration: InputDecoration(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(
                        color: const Color(0xFFA78BFA).withValues(alpha: 0.5),
                      ),
                    ),
                    filled: true,
                    fillColor: Colors.black.withValues(alpha: 0.4),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'coins',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.white.withValues(alpha: 0.4),
                ),
              ),
              const Spacer(),
              _presetButton('Min', _allowedMin),
              const SizedBox(width: 4),
              _presetButton('Suggested', widget.estimation.suggestedBudget),
              const SizedBox(width: 4),
              _presetButton('Max', _allowedMax),
            ],
          ),
          const SizedBox(height: 12),

          // Slider
          SliderTheme(
            data: SliderThemeData(
              activeTrackColor: _isTooLow
                  ? const Color(0xFFef4444)
                  : _isInRange
                      ? const Color(0xFF10b981)
                      : const Color(0xFFf59e0b),
              inactiveTrackColor: Colors.white.withValues(alpha: 0.08),
              thumbColor: _isTooLow
                  ? const Color(0xFFef4444)
                  : _isInRange
                      ? const Color(0xFF10b981)
                      : const Color(0xFFf59e0b),
              trackHeight: 6,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
              overlayColor: Colors.transparent,
            ),
            child: Slider(
              value: _userBudget.toDouble().clamp(1, _sliderMax.toDouble()),
              min: 1,
              max: _sliderMax.toDouble(),
              onChanged: (v) => _setBudget(v.round()),
            ),
          ),

          // Zone labels
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '❌ Too low',
                  style: TextStyle(
                    fontSize: 9,
                    color: const Color(0xFFef4444).withValues(alpha: 0.5),
                  ),
                ),
                Text(
                  '⚠️ Too high',
                  style: TextStyle(
                    fontSize: 9,
                    color: const Color(0xFFf59e0b).withValues(alpha: 0.5),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Risk + Success + Status
          Row(
            children: [
              _statusPill(
                icon: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _riskColor,
                    boxShadow: [BoxShadow(color: _riskColor, blurRadius: 6)],
                  ),
                ),
                label: 'Risk:',
                value: _risk,
                valueColor: _riskColor,
              ),
              const SizedBox(width: 8),
              _statusPill(
                label: 'Success:',
                value: '$_successRate%',
                valueColor: _riskColor,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  decoration: BoxDecoration(
                    color: _isTooLow
                        ? const Color(0xFFef4444).withValues(alpha: 0.1)
                        : _isTooHigh
                            ? const Color(0xFFf59e0b).withValues(alpha: 0.08)
                            : const Color(0xFF10b981).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: _isTooLow
                          ? const Color(0xFFef4444).withValues(alpha: 0.2)
                          : _isTooHigh
                              ? const Color(0xFFf59e0b).withValues(alpha: 0.15)
                              : const Color(0xFF10b981).withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _isTooLow ? '❌' : _isTooHigh ? '⚠️' : '✅',
                        style: const TextStyle(fontSize: 12),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _isTooLow ? 'REFUSED' : _isTooHigh ? 'TOO HIGH' : 'OK',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: _isTooLow
                              ? const Color(0xFFef4444)
                              : _isTooHigh
                                  ? const Color(0xFFf59e0b)
                                  : const Color(0xFF10b981),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _presetButton(String label, int value) {
    final isSelected = _userBudget == value;
    return GestureDetector(
      onTap: () => _setBudget(value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFFA78BFA).withValues(alpha: 0.15)
              : Colors.black.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: isSelected
                ? const Color(0xFFA78BFA).withValues(alpha: 0.4)
                : Colors.white.withValues(alpha: 0.08),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            fontFamily: 'JetBrains Mono',
            color: isSelected ? const Color(0xFFA78BFA) : Colors.white38,
          ),
        ),
      ),
    );
  }

  Widget _statusPill({Widget? icon, required String label, required String value, required Color valueColor}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          children: [
            if (icon != null) ...[icon, const SizedBox(width: 6)],
            Text(
              label,
              style: TextStyle(fontSize: 11, color: Colors.white.withValues(alpha: 0.5)),
            ),
            const SizedBox(width: 4),
            Text(
              value,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: valueColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExecutionModeToggle() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'EXECUTION MODE',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Colors.white.withValues(alpha: 0.5),
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _modeOption(
                mode: 'safe',
                icon: LucideIcons.shield,
                label: 'Safe Mode',
                description: 'Stop if budget reached',
                color: const Color(0xFF10b981),
                recommended: true,
              ),
              const SizedBox(width: 8),
              _modeOption(
                mode: 'unlimited',
                icon: LucideIcons.infinity,
                label: 'Unlimited',
                description: 'No limit, risky',
                color: const Color(0xFFf59e0b),
                recommended: false,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _modeOption({
    required String mode,
    required IconData icon,
    required String label,
    required String description,
    required Color color,
    required bool recommended,
  }) {
    final isSelected = _executionMode == mode;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _executionMode = mode),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: isSelected ? color.withValues(alpha: 0.1) : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected ? color.withValues(alpha: 0.4) : Colors.white.withValues(alpha: 0.06),
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(icon, color: isSelected ? color : Colors.white38, size: 18),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? color : Colors.white54,
                ),
              ),
              Text(
                description,
                style: TextStyle(
                  fontSize: 9,
                  color: isSelected ? color.withValues(alpha: 0.7) : Colors.white30,
                ),
                textAlign: TextAlign.center,
              ),
              if (recommended) ...[
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'Recommended',
                    style: TextStyle(
                      fontSize: 8,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildConfirmButton() {
    final modeLabel = _executionMode == 'safe' ? 'Safe' : 'Unlimited';
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: !_canGenerate || widget.isGenerating
              ? LinearGradient(colors: [Colors.grey.shade800, Colors.grey.shade900])
              : AppTheme.primaryGradient,
          boxShadow: [
            if (_canGenerate && !widget.isGenerating)
              BoxShadow(
                color: AppTheme.neonCyan.withOpacity(0.3),
                blurRadius: 15,
                offset: const Offset(0, 4),
              ),
          ],
        ),
        child: ElevatedButton(
          onPressed: !_canGenerate || widget.isGenerating
              ? null
              : () => widget.onConfirm(_userBudget, _executionMode),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            disabledBackgroundColor: Colors.transparent,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: widget.isGenerating
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(LucideIcons.sparkles, size: 18, color: Colors.black),
                    const SizedBox(width: 8),
                    Text(
                      'Confirm & Generate ($_userBudget coins • $modeLabel)',
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
