import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/animated_background.dart';
import '../../../widgets/buy_coins_sheet.dart';
import '../../../widgets/glass_button.dart';
import '../../../widgets/glass_card.dart';
import '../repositories/workflow_repository.dart';
import '../widgets/workflow_preview_widget.dart';
import 'workflow_creation_result_screen.dart';

class AiWorkflowCreationScreen extends StatefulWidget {
  const AiWorkflowCreationScreen({super.key});

  @override
  State<AiWorkflowCreationScreen> createState() =>
      _AiWorkflowCreationScreenState();
}

class _AiWorkflowCreationScreenState extends State<AiWorkflowCreationScreen> {
  final WorkflowRepository _repository = WorkflowRepository();
  final TextEditingController _promptController = TextEditingController();

  Timer? _estimateDebounce;

  bool _isEstimating = false;
  bool _isGenerating = false;
  bool _isCreating = false;

  String? _error;
  int? _estimatedPct;
  int? _currentBalance;

  Map<String, dynamic>? _generatedWorkflow;
  String _suggestedName = '';
  String _explanation = '';

  static const List<String> _suggestions = [
    'Create a customer support workflow that classifies incoming messages, searches a knowledge base, and escalates urgent issues.',
    'Build a lead qualification flow that captures webhook payloads, enriches lead company data, and routes high intent leads to sales.',
    'Generate an onboarding workflow that sends welcome messages, provisions user accounts, and notifies managers when complete.',
    'Create a monitoring flow that checks API health every 5 minutes and pushes incident alerts to chat.',
  ];

  @override
  void initState() {
    super.initState();
    _promptController.addListener(_onPromptChanged);
  }

  @override
  void dispose() {
    _estimateDebounce?.cancel();
    _promptController.removeListener(_onPromptChanged);
    _promptController.dispose();
    super.dispose();
  }

  void _onPromptChanged() {
    final prompt = _promptController.text.trim();
    _estimateDebounce?.cancel();

    if (prompt.isEmpty) {
      setState(() {
        _estimatedPct = null;
      });
      return;
    }

    _estimateDebounce = Timer(const Duration(milliseconds: 400), () {
      _estimate(prompt);
    });
  }

  Future<void> _estimate(String prompt) async {
    if (!mounted) return;

    setState(() {
      _isEstimating = true;
    });

    try {
      final estimate = await _repository.estimatePricing(
        feature: 'workflow-generation',
        signal: prompt,
      );

      if (!mounted) return;
      setState(() {
        _estimatedPct = (estimate['estimatedPct'] as num?)?.toInt();
        _currentBalance = (estimate['currentBalance'] as num?)?.toInt();
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _estimatedPct = null;
      });
    } finally {
      if (!mounted) return;
      setState(() {
        _isEstimating = false;
      });
    }
  }

  Future<void> _generate() async {
    final prompt = _promptController.text.trim();
    if (prompt.isEmpty || _isGenerating) return;

    setState(() {
      _isGenerating = true;
      _error = null;
      _generatedWorkflow = null;
      _explanation = '';
      _suggestedName = '';
    });

    try {
      final estimate = await _repository.estimatePricing(
        feature: 'workflow-generation',
        signal: prompt,
      );

      final canAfford = estimate['canAffordMinimum'] == true;
      final estimatedPct = (estimate['estimatedPct'] as num?)?.toInt() ?? 0;
      final currentBalance = (estimate['currentBalance'] as num?)?.toInt() ?? 0;

      setState(() {
        _estimatedPct = estimatedPct;
        _currentBalance = currentBalance;
      });

      if (!canAfford) {
        setState(() {
          _error =
              'Insufficient PCT balance: $currentBalance available, ${(estimate['minimumPct'] as num?)?.toInt() ?? estimatedPct} minimum required.';
        });

        await BuyCoinsSheet.show(
          context,
          currentBalance: _currentBalance ?? 0,
          onPurchaseComplete: () => _estimate(prompt),
        );
        return;
      }

      final response = await _repository.aiGenerateWorkflow(prompt: prompt);
      final workflow = response['workflow'];
      if (workflow is! Map<String, dynamic>) {
        throw Exception('Invalid AI workflow payload');
      }

      if (!mounted) return;
      setState(() {
        _generatedWorkflow = workflow;
        _suggestedName =
            (response['suggestedName'] ?? 'AI Workflow').toString();
        _explanation = (response['explanation'] ?? '').toString();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
      });
    } finally {
      if (!mounted) return;
      setState(() {
        _isGenerating = false;
      });
    }
  }

  Future<void> _createWorkflow() async {
    if (_generatedWorkflow == null || _isCreating) return;

    setState(() {
      _isCreating = true;
      _error = null;
    });

    try {
      final workflow = await _repository.createWorkflow({
        'name': _suggestedName.isEmpty ? 'AI Workflow' : _suggestedName,
        'description': _promptController.text.trim(),
        'triggerType': 'manual',
        'templateId': 'manual',
        'metadata': {
          'aiGeneratedWorkflow': _generatedWorkflow,
          'aiExplanation': _explanation,
          'isAiGenerated': true,
          'prompt': _promptController.text.trim(),
        },
      });

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => WorkflowCreationResultScreen(
            workflow: workflow,
            sourceLabel: 'AI',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
      });
    } finally {
      if (!mounted) return;
      setState(() {
        _isCreating = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final canGenerate =
        _promptController.text.trim().isNotEmpty && !_isGenerating;

    return Scaffold(
      backgroundColor: AppTheme.bgPrimary,
      body: Stack(
        children: [
          const Positioned.fill(child: AnimatedBackground()),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppTheme.glassBg,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppTheme.glassBorder),
                          ),
                          child: const Icon(Icons.arrow_back_ios_new,
                              color: AppTheme.textSecondary, size: 16),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'AI Workflow Creation',
                          style: GoogleFonts.inter(
                            color: AppTheme.textPrimary,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  GlassCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Describe the workflow you want',
                          style: TextStyle(
                            color: AppTheme.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _promptController,
                          maxLines: 6,
                          style: const TextStyle(color: AppTheme.textPrimary),
                          decoration: InputDecoration(
                            hintText:
                                'Example: Build a support workflow with triage, KB retrieval, and escalation.',
                            hintStyle:
                                const TextStyle(color: AppTheme.textTertiary),
                            filled: true,
                            fillColor: AppTheme.glassBg,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide:
                                  const BorderSide(color: AppTheme.glassBorder),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _suggestions.map((suggestion) {
                            return GestureDetector(
                              onTap: () => _promptController.text = suggestion,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 8),
                                decoration: BoxDecoration(
                                  color: AppTheme.glassBg,
                                  borderRadius: BorderRadius.circular(10),
                                  border:
                                      Border.all(color: AppTheme.glassBorder),
                                ),
                                child: Text(
                                  suggestion,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppTheme.textSecondary,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: GlassButton(
                                text: _isGenerating
                                    ? 'Generating...'
                                    : 'Generate Workflow',
                                onPressed: canGenerate ? _generate : () {},
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _isEstimating
                              ? 'Estimating PCT cost...'
                              : 'Estimated charge: ${_estimatedPct ?? '-'} PCT${_currentBalance != null ? '  |  Balance: $_currentBalance PCT' : ''}',
                          style: const TextStyle(
                              color: AppTheme.textTertiary, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (_generatedWorkflow != null)
                    GlassCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _suggestedName,
                            style: GoogleFonts.inter(
                              color: AppTheme.textPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          if (_explanation.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              _explanation,
                              style: const TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                          const SizedBox(height: 10),
                          WorkflowPreviewWidget(
                            workflowJson: _generatedWorkflow,
                            title: 'Generated Preview',
                            height: 280,
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: GlassButton(
                                  text: _isCreating
                                      ? 'Creating...'
                                      : 'Use This Workflow',
                                  gradient: const LinearGradient(
                                    colors: [
                                      AppTheme.neonGreen,
                                      AppTheme.neonCyan,
                                    ],
                                  ),
                                  onPressed:
                                      _isCreating ? () {} : _createWorkflow,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    GlassCard(
                      padding: const EdgeInsets.all(12),
                      borderColor: AppTheme.errorColor.withOpacity(0.35),
                      backgroundColor: AppTheme.errorColor.withOpacity(0.08),
                      child: Text(
                        _error!,
                        style: const TextStyle(
                          color: AppTheme.errorColor,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
