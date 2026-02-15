import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:promptchain_mobile/theme/app_theme.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:promptchain_mobile/services/api_service.dart';
import 'package:promptchain_mobile/models/analysis_response_model.dart';
import 'package:promptchain_mobile/models/template.model.dart';
import 'package:promptchain_mobile/models/code_generation_response.dart';
import 'package:promptchain_mobile/features/contract_generation/widgets/template_preview_card.dart';
import 'package:promptchain_mobile/features/contract_generation/widgets/dynamic_form.dart';

// Components
import 'components/ai_model_config.dart';
import 'components/roles_manager.dart';
import 'components/template_selector.dart';
import 'components/prompt_input.dart';
import 'components/agent_orchestrator.dart';
import 'components/code_preview.dart';
import 'components/visual_editor.dart';
import 'components/simulation_panel.dart';
import 'components/security_gates.dart';
import 'components/reliability_score.dart';
import 'components/optimizer_panel.dart';
import 'components/generation_mode_selector.dart';
import 'components/advanced_customizer.dart';
import 'package:promptchain_mobile/widgets/security_audit_panel.dart';
import 'package:promptchain_mobile/models/security_audit_model.dart';

class GenerateScreen extends StatefulWidget {
  const GenerateScreen({super.key});

  @override
  State<GenerateScreen> createState() => _GenerateScreenState();
}

class _GenerateScreenState extends State<GenerateScreen> {
  int _currentStep = 0;
  bool _isProcessing = false;
  bool _useAIGeneration = true; // Default: AI mode (matches web)
  AnalysisResponse? _analysisData;
  SmartContractTemplate? _selectedTemplate;
  List<String> _foundParameters = [];
  String? _generatedCode;
  CodeGenerationResponse? _codeGeneration;

  // Template mode state (matches web)
  List<SmartContractTemplate> _templates = [];
  bool _templatesLoading = false;
  String? _templatesError;
  String? _selectedTemplateId;
  Map<String, int>? _matchScores;
  SecurityAuditResult? _securityAudit;

  // Advanced customization (matches web)
  List<String> _enabledFeatures = [];
  AdvancedFillOptions _advancedOptions = AdvancedFillOptions();

  // Pipeline steps
  final List<String> _steps = ['Intent', 'Template', 'Generate', 'Security', 'Deploy'];

  final ApiService _apiService = ApiService();

  // ─── Generation Mode Toggle ───
  void _handleGenerationModeChange(String mode) {
    setState(() {
      _useAIGeneration = mode == 'ai';
      _currentStep = 0;
      _analysisData = null;
      _generatedCode = null;
      _codeGeneration = null;
      _selectedTemplate = null;
      _selectedTemplateId = null;
      _foundParameters = [];
      _enabledFeatures = [];
      _templatesError = null;
      _matchScores = null;
    });

    // Load templates when switching to template mode (matches web useEffect)
    if (mode == 'template') {
      _loadTemplates();
    }
  }

  // ─── Load Templates from API (matches web useEffect) ───
  Future<void> _loadTemplates() async {
    setState(() {
      _templatesLoading = true;
      _templatesError = null;
    });

    try {
      final data = await _apiService.getTemplates();
      if (!mounted) return;

      setState(() {
        _templates = (data as List)
            .map((json) => SmartContractTemplate.fromJson(json as Map<String, dynamic>))
            .toList();
        _templatesLoading = false;
        // Auto-select first template if none selected
        if (_selectedTemplateId == null && _templates.isNotEmpty) {
          _selectedTemplateId = _templates.first.id;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _templatesError = e.toString();
        _templatesLoading = false;
      });
    }
  }

  // ─── Template Change Handler (matches web handleTemplateChange) ───
  Future<void> _handleTemplateChange(String templateId) async {
    try {
      final data = await _apiService.getTemplateById(templateId);
      if (!mounted) return;

      setState(() {
        _selectedTemplate = SmartContractTemplate.fromJson(data);
        _selectedTemplateId = _selectedTemplate!.id;
        _enabledFeatures = [];
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Template switched to ${_selectedTemplate!.name}'),
          backgroundColor: Colors.green.shade800,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load template: $e')),
      );
    }
  }

  // ─── Build Synthetic Template from AI Response (matches web) ───
  SmartContractTemplate _buildSyntheticTemplate(CodeGenerationResponse response) {
    final blueprint = response.codeGeneration.blueprint;
    final analysis = response.analysis;

    final params = analysis.parameters.entries.map((e) {
      final value = e.value;
      return TemplateParameter(
        key: e.key,
        label: e.key.substring(0, 1).toUpperCase() +
            e.key.substring(1).replaceAllMapped(RegExp(r'[A-Z]'), (m) => ' ${m.group(0)}'),
        description: '${e.key}: $value',
        type: value is num ? 'number' : 'string',
        required: true,
        defaultValue: '$value',
      );
    }).toList();

    String category = 'token';
    final dt = analysis.detectedType.toLowerCase();
    if (dt.contains('nft')) {
      category = 'nft';
    } else if (dt.contains('dao')) {
      category = 'dao';
    } else if (dt.contains('defi')) {
      category = 'defi';
    }

    String complexity = 'beginner';
    if (analysis.confidenceScore < 50) {
      complexity = 'advanced';
    } else if (analysis.confidenceScore < 80) {
      complexity = 'intermediate';
    }

    return SmartContractTemplate(
      id: 'ai-generated-${DateTime.now().millisecondsSinceEpoch}',
      name: blueprint.contractName.isNotEmpty ? blueprint.contractName : analysis.detectedType,
      category: category,
      version: blueprint.solidityVersion,
      description: analysis.summary,
      tags: analysis.features,
      baseCode: response.codeGeneration.code,
      imports: blueprint.imports,
      parameters: params,
      complexity: complexity,
      estimatedGasUsage: '~${(response.codeGeneration.code.length * 0.8).round()}',
      auditStatus: 'none',
      matchKeywords: analysis.features,
      relatedFeatures: analysis.features,
    );
  }

  // ─── Prompt Submit: routes to AI or Template mode ───
  void _handlePromptSubmit(String prompt, {String? modifiedSummary}) async {
    if (_useAIGeneration) {
      _handleAIGeneration(prompt, modifiedSummary: modifiedSummary);
    } else {
      _handleTemplateFlow(prompt);
    }
  }

  // ─── AI Mode: Full end-to-end pipeline ───
  void _handleAIGeneration(String prompt, {String? modifiedSummary}) async {
    setState(() {
      _isProcessing = true;
      _currentStep = 1;
      _selectedTemplate = null;
      _generatedCode = null;
      _codeGeneration = null;
    });

    try {
      // If user edited the summary, prepend it to the prompt for better context
      final generationPrompt = modifiedSummary != null && modifiedSummary.isNotEmpty
          ? 'Based on this refined description: $modifiedSummary\n\nOriginal prompt: $prompt'
          : prompt;
      final result = await _apiService.generateSmartContract(generationPrompt);
      final response = CodeGenerationResponse.fromJson(result);

      if (!mounted) return;

      setState(() {
        _codeGeneration = response;
        _analysisData = response.analysis;
        _generatedCode = response.codeGeneration.code;

        // Extract security audit from integrated pipeline
        if (response.securityAudit != null) {
          _securityAudit = response.securityAudit;
        }

        if (response.success) {
          _selectedTemplate = _buildSyntheticTemplate(response);
          _currentStep = 3; // Jump to code review (matches web)
        } else {
          _currentStep = 2;
        }
        _isProcessing = false;
      });

      if (response.success) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '✅ Contract generated in ${response.codeGeneration.totalIterations} iteration(s)!',
            ),
            backgroundColor: Colors.green.shade800,
          ),
        );
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('❌ Generation failed after multiple attempts'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isProcessing = false;
        _currentStep = 0;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed: $e')),
      );
    }
  }

  // ─── Template Mode: Analyze → Select → Fill ───
  void _handleTemplateFlow(String prompt) async {
    setState(() {
      _isProcessing = true;
      _currentStep = 1;
      _codeGeneration = null;
    });

    try {
      // Step 1: Analyze intent
      final analysisResult = await _apiService.analyzeIntent(prompt);
      final analysis = AnalysisResponse.fromJson(analysisResult);

      if (!mounted) return;
      setState(() => _analysisData = analysis);

      // Step 2: Auto-select best template
      try {
        final selectionResult = await _apiService.selectTemplate(analysis.toJson());
        final templateData = await _apiService.getTemplateById(selectionResult['templateId']);

        if (!mounted) return;

        setState(() {
          _selectedTemplate = SmartContractTemplate.fromJson(templateData);
          _selectedTemplateId = _selectedTemplate!.id;
          _foundParameters = List<String>.from(selectionResult['foundParameters'] ?? []);

          // Build match scores for TemplateSelector
          _matchScores = {
            selectionResult['templateId'] as String: selectionResult['matchScore'] as int,
          };

          _currentStep = 2; // Show TemplatePreview + DynamicForm (matches web)
          _isProcessing = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Analysis complete! Template selected automatically.'),
            backgroundColor: Colors.green,
          ),
        );
      } catch (templateError) {
        if (!mounted) return;
        setState(() {
          _currentStep = 2;
          _isProcessing = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Analysis complete! Please select a template.')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isProcessing = false;
        _currentStep = 0;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to process request: $e')),
      );
    }
  }

  // ─── Template Mode: Fill Parameters → Generate Code (matches web handleDynamicFormSubmit) ───
  void _handleContractGeneration(Map<String, dynamic> params) async {
    if (_selectedTemplate == null) return;

    setState(() => _isProcessing = true);

    try {
      // Use advanced fill when features are enabled or options changed (matches web)
      if (_enabledFeatures.isNotEmpty || _advancedOptions.license != 'MIT' || _advancedOptions.natspec) {
        final result = await _apiService.fillTemplateAdvanced(
          _selectedTemplate!.id,
          params,
          _enabledFeatures,
          [],
          _advancedOptions.toJson(),
        );

        if (!mounted) return;

        setState(() {
          _generatedCode = result['code'];
          _currentStep = 2;
          _isProcessing = false;
        });

        // Show warnings if any
        final warnings = List<String>.from(result['warnings'] ?? []);
        for (final w in warnings) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('⚠️ $w'), backgroundColor: Colors.amber.shade800),
          );
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ Contract generated with ${_enabledFeatures.length} feature(s)!'),
            backgroundColor: Colors.green.shade800,
          ),
        );
      } else {
        final result = await _apiService.fillTemplate(_selectedTemplate!.id, params);

        if (!mounted) return;

        setState(() {
          _generatedCode = result['filledCode'];
          _currentStep = 2;
          _isProcessing = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Contract generated successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isProcessing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Generation failed: $e')),
      );
    }
  }

  // ─── Analysis (intent validation) ───
  void _handleAnalyze(String prompt) async {
    setState(() => _isProcessing = true);

    try {
      final result = await _apiService.analyzeIntent(prompt);

      if (!mounted) return;

      setState(() {
        _analysisData = AnalysisResponse.fromJson(result);
        _isProcessing = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isProcessing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Analysis failed: $e')),
      );
    }
  }

  // ─── Re-analyze (edit summary) ───
  void _handleReanalyze(String prompt, String modifiedSummary) async {
    setState(() => _isProcessing = true);

    try {
      final previousStructure = _analysisData != null
          ? '''
PREVIOUS ANALYSIS STRUCTURE TO MAINTAIN:
- Detected Type: ${_analysisData!.detectedType}
- Features: ${_analysisData!.features.join(', ')}
- Parameters Keys: ${_analysisData!.parameters.keys.join(', ')}
- Risks: ${_analysisData!.risks.join(', ')}

IMPORTANT: Keep the EXACT same structure, only update values based on the new description.
Use the SAME parameter key names: ${_analysisData!.parameters.keys.map((k) => '"$k"').join(', ')}'''
          : '';

      final reanalysisPrompt = '''You are refining a smart contract analysis based on user modifications.

USER'S REFINED DESCRIPTION: "$modifiedSummary"

$previousStructure

INSTRUCTIONS:
1. Parse the refined description for updated values
2. Maintain EXACT same parameter key names from previous analysis
3. Keep features and risks in the same format
4. Only update VALUES that changed, preserve structure
5. Return valid JSON with the same structure

Output ONLY valid JSON, NO additional text.''';

      final result = await _apiService.analyzeIntent(reanalysisPrompt);

      if (!mounted) return;

      setState(() {
        _analysisData = AnalysisResponse.fromJson(result);
        _isProcessing = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Analysis updated with your changes!')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isProcessing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Re-analysis failed: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(LucideIcons.zap, color: AppTheme.neonCyan, size: 20),
            const SizedBox(width: 8),
            RichText(
              text: TextSpan(
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      fontFamily: 'SpaceGrotesk',
                    ),
                children: const [
                  TextSpan(text: 'Prompt'),
                  TextSpan(text: 'Chain', style: TextStyle(color: AppTheme.neonCyan)),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(icon: const Icon(LucideIcons.menu), onPressed: () {}),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildPipelineStepper(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Step 0: Configuration & Prompt ──
                    if (_currentStep == 0) ...[
                      // Generation Mode Toggle (AI vs Template)
                      GenerationModeSelector(
                        mode: _useAIGeneration ? 'ai' : 'template',
                        onChanged: _handleGenerationModeChange,
                      ).animate().fadeIn().slideY(begin: 0.1),
                      const SizedBox(height: 16),

                      // AI Model Config (AI mode only)
                      if (_useAIGeneration) ...[
                        const AIModelConfig().animate().fadeIn().slideY(begin: 0.1, delay: 100.ms),
                        const SizedBox(height: 16),
                      ],

                      // Template Selector (Template mode only — dynamic from API)
                      if (!_useAIGeneration) ...[
                        TemplateSelector(
                          templates: _templates,
                          selectedId: _selectedTemplateId,
                          onSelect: _handleTemplateChange,
                          isLoading: _templatesLoading,
                          matchScores: _matchScores,
                        ).animate().fadeIn().slideY(begin: 0.1, delay: 100.ms),
                        if (_templatesError != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Templates unavailable: $_templatesError',
                            style: TextStyle(color: Colors.red.shade300, fontSize: 12),
                          ),
                        ],
                        const SizedBox(height: 16),
                      ],

                      const RolesManager().animate().fadeIn().slideY(begin: 0.1, delay: 200.ms),
                      const SizedBox(height: 16),

                      PromptInput(
                        onSubmit: _handlePromptSubmit,
                        onAnalyze: _handleAnalyze,
                        onReanalyze: _handleReanalyze,
                        analysisResult: _analysisData,
                        isAnalyzing: _isProcessing && _analysisData == null,
                        isGenerating: _isProcessing && _analysisData != null,
                      ).animate().fadeIn().slideY(begin: 0.1, delay: 300.ms),
                    ],

                    // ── Processing indicator ──
                    if (_currentStep > 0) ...[
                      AgentOrchestrator(isActive: _isProcessing),
                    ],

                    // ── Step 2 (Template mode, no code yet): TemplatePreview + AdvancedCustomizer + DynamicForm ──
                    if (_currentStep >= 2 && _selectedTemplate != null && !_useAIGeneration && _generatedCode == null) ...[
                      const SizedBox(height: 16),

                      // Template Preview (metadata only)
                      TemplatePreviewCard(template: _selectedTemplate!).animate().fadeIn(),
                      const SizedBox(height: 16),

                      // Template Selector strip (for manual switching)
                      TemplateSelector(
                        templates: _templates,
                        selectedId: _selectedTemplateId,
                        onSelect: _handleTemplateChange,
                        isLoading: _templatesLoading,
                        matchScores: _matchScores,
                      ).animate().fadeIn(),
                      const SizedBox(height: 16),

                      // Advanced Customizer (if template has features — matches web)
                      if (_selectedTemplate!.features.isNotEmpty) ...[
                        AdvancedCustomizer(
                          features: _selectedTemplate!.features,
                          enabledFeatures: _enabledFeatures,
                          onFeaturesChange: (features) => setState(() => _enabledFeatures = features),
                          options: _advancedOptions,
                          onOptionsChange: (options) => setState(() => _advancedOptions = options),
                        ).animate().fadeIn(),
                        const SizedBox(height: 16),
                      ],

                      // DynamicForm for parameter filling
                      DynamicForm(
                        template: _selectedTemplate!,
                        foundParameters: _foundParameters,
                        onSubmit: _handleContractGeneration,
                        isLoading: _isProcessing,
                      ).animate().fadeIn(),
                    ],

                    // ── Step 2+: Code generated (both modes) — TemplatePreview with code ──
                    if (_currentStep >= 2 && _selectedTemplate != null && _generatedCode != null) ...[
                      const SizedBox(height: 16),
                      TemplatePreviewCard(
                        template: _selectedTemplate!,
                        generatedCode: _generatedCode,
                      ).animate().fadeIn(),
                    ],

                    // ── Step 2+: Code Display ──
                    if (_currentStep >= 2 && _generatedCode != null) ...[                      const SizedBox(height: 16),
                      VisualEditor(
                        code: _generatedCode!,
                        contractName: _selectedTemplate?.name,
                        onCodeChanged: (code) => setState(() => _generatedCode = code),
                      ).animate().fadeIn(),
                    ],

                    // ── Step 2: Advance to Security ──
                    if (_currentStep == 2 && _generatedCode != null) ...[
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            setState(() => _currentStep = 3);
                            Future.delayed(3.seconds, () {
                              if (mounted) setState(() => _currentStep = 4);
                            });
                          },
                          icon: const Icon(LucideIcons.shieldCheck),
                          label: const Text('Run Security Audit'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.neonCyan.withValues(alpha: 0.1),
                            foregroundColor: AppTheme.neonCyan,
                            side: const BorderSide(color: AppTheme.neonCyan),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                        ),
                      ).animate().fadeIn(),
                    ],

                    // ── Step 3+: Security, Optimizer, Simulation ──
                    if (_currentStep >= 3) ...[
                      const SizedBox(height: 20),

                      // AI Generation Info Card
                      if (_codeGeneration != null) ...[
                        _buildAIGenerationInfoCard(),
                        const SizedBox(height: 16),
                      ],

                      ReliabilityScore(score: _currentStep >= 4 ? 96 : 45).animate().fadeIn(),
                      const SizedBox(height: 12),
                      SecurityGates(passedGates: _currentStep >= 4 ? 6 : 2).animate().fadeIn(),
                      const SizedBox(height: 12),
                      OptimizerPanel(
                        code: _generatedCode,
                        onCodeOptimized: (optimizedCode) {
                          setState(() => _generatedCode = optimizedCode);
                        },
                      ).animate().fadeIn(),
                      const SizedBox(height: 12),
                      SecurityAuditPanel(
                        code: _generatedCode,
                        contractName: _selectedTemplate?.name,
                        initialAudit: _securityAudit,
                        onAuditComplete: (result) {
                          setState(() => _securityAudit = result);
                        },
                      ).animate().fadeIn(),
                      const SizedBox(height: 12),
                      SimulationPanel(
                        code: _generatedCode,
                        contractName: _selectedTemplate?.name,
                      ).animate().fadeIn(),
                    ],

                    // ── Step 4: Deploy ──
                    if (_currentStep >= 4) ...[
                      const SizedBox(height: 30),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () {},
                          icon: const Icon(LucideIcons.rocket),
                          label: const Text('Deploy to Hedera'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.neonCyan,
                            foregroundColor: Colors.black,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                        ),
                      ).animate().fadeIn().scale(),
                    ],

                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── AI Generation Info Card ───
  Widget _buildAIGenerationInfoCard() {
    final cg = _codeGeneration!;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.neonGreen.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.neonGreen.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(LucideIcons.sparkles, color: AppTheme.neonGreen, size: 18),
              const SizedBox(width: 8),
              const Text(
                'AI Generation Result',
                style: TextStyle(
                  color: AppTheme.neonGreen,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: cg.success ? Colors.green.withValues(alpha: 0.2) : Colors.red.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  cg.success ? 'SUCCESS' : 'FAILED',
                  style: TextStyle(
                    color: cg.success ? Colors.green : Colors.red,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildInfoChip('Iterations', '${cg.codeGeneration.totalIterations}'),
              const SizedBox(width: 12),
              _buildInfoChip('Time', '${(cg.totalTime / 1000).toStringAsFixed(1)}s'),
              const SizedBox(width: 12),
              _buildInfoChip('Code', '${cg.codeGeneration.code.length} chars'),
            ],
          ),
          if (cg.codeGeneration.compilation.success) ...[
            const SizedBox(height: 8),
            const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green, size: 14),
                SizedBox(width: 4),
                Text(
                  'Compilation successful',
                  style: TextStyle(color: Colors.green, fontSize: 12),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoChip(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.glassBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.glassBorder),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              color: AppTheme.neonCyan,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              color: AppTheme.textTertiary,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPipelineStepper() {
    return Container(
      height: 50,
      width: double.infinity,
      padding: const EdgeInsets.only(left: 16, top: 8, bottom: 8),
      color: Colors.black.withValues(alpha: 0.2),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _steps.length,
        separatorBuilder: (_, __) => Container(
          width: 20,
          alignment: Alignment.center,
          child: Container(height: 1, color: Colors.white24),
        ),
        itemBuilder: (context, index) {
          final isCompleted = index < _currentStep;
          final isCurrent = index == _currentStep;
          return GestureDetector(
            onTap: isCompleted ? () => setState(() => _currentStep = index) : null,
            child: Row(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: isCompleted || isCurrent ? AppTheme.neonCyan : Colors.transparent,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isCompleted || isCurrent ? AppTheme.neonCyan : Colors.white24,
                    ),
                  ),
                  child: isCompleted
                      ? const Icon(Icons.check, size: 14, color: Colors.black)
                      : Center(
                          child: Text(
                            '${index + 1}',
                            style: TextStyle(
                              fontSize: 10,
                              color: isCurrent ? Colors.black : Colors.white54,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                ),
                const SizedBox(width: 8),
                Text(
                  _steps[index],
                  style: TextStyle(
                    color: isCompleted || isCurrent ? Colors.white : Colors.white54,
                    fontSize: 12,
                    fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
