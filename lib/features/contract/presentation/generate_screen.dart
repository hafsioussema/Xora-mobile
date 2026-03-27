import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:promptchain_mobile/theme/app_theme.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:promptchain_mobile/services/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:promptchain_mobile/models/analysis_response_model.dart';
import 'package:promptchain_mobile/models/template.model.dart';
import 'package:promptchain_mobile/models/code_generation_response.dart';
import 'package:promptchain_mobile/models/budget_guard_model.dart';
import 'package:promptchain_mobile/features/contract_generation/widgets/template_preview_card.dart';
import 'package:promptchain_mobile/features/contract_generation/widgets/dynamic_form.dart';

// Components
import 'components/ai_model_config.dart';
import 'components/roles_manager.dart';
import 'components/template_selector.dart';
import 'components/prompt_input.dart';
import 'components/agent_orchestrator.dart';
import 'components/visual_editor.dart';
import 'components/simulation_panel.dart';
import 'components/security_gates.dart';
import 'components/reliability_score.dart';
import 'components/optimizer_panel.dart';
import 'components/generation_mode_selector.dart';
import 'components/advanced_customizer.dart';
import 'components/deployment_panel.dart';
import 'package:promptchain_mobile/widgets/security_audit_panel.dart';
import 'package:promptchain_mobile/models/security_audit_model.dart';
import 'package:promptchain_mobile/widgets/animated_background.dart';

class GenerateScreen extends StatefulWidget {
  const GenerateScreen({super.key});

  @override
  State<GenerateScreen> createState() => _GenerateScreenState();
}

class _GenerateScreenState extends State<GenerateScreen>
    with TickerProviderStateMixin {
  int _currentStep = 0;
  bool _isProcessing = false;
  bool _useAIGeneration = true; // Default: AI mode (matches web)
  bool _isExpertMode = false; // Simple mode by default (beginner-friendly)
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

  // Budget Guard state (matches web)
  CostEstimation? _costEstimation;
  ({int coinsUsed, int totalBudget, String mode})? _generationCost;

  // Animation controllers
  late AnimationController _pulseController;
  int _processingStage = 0;
  final _processingStages = [
    '🔍 Analyzing your intent...',
    '🧠 AI is thinking...',
    '⚙️ Generating Solidity code...',
    '🔬 Compiling & verifying...',
    '✨ Almost there...',
  ];
  // Real-time SSE message (overrides fake cycling stages when streaming)
  String? _streamingMessage;

  // Advanced customization (matches web)
  List<String> _enabledFeatures = [];
  AdvancedFillOptions _advancedOptions = AdvancedFillOptions();

  // Pipeline steps
  final List<String> _steps = ['Intent', 'Template', 'Generate', 'Security', 'Deploy'];

  final ApiService _apiService = ApiService();

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    _loadModePreference();
  }

  Future<void> _loadModePreference() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _isExpertMode = prefs.getBool('isExpertMode') ?? false);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _toggleMode(bool expert) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isExpertMode', expert);
    setState(() => _isExpertMode = expert);
  }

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
      _costEstimation = null;
      _generationCost = null;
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
        _templates = (data is List ? data : [])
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
  void _handlePromptSubmit(String prompt, {String? modifiedSummary, int? budget, String? executionMode}) async {
    if (_useAIGeneration) {
      _handleAIGeneration(prompt, modifiedSummary: modifiedSummary, budget: budget, executionMode: executionMode);
    } else {
      _handleTemplateFlow(prompt);
    }
  }

  // ─── AI Mode: Full end-to-end pipeline with SSE streaming ───
  void _handleAIGeneration(String prompt, {String? modifiedSummary, int? budget, String? executionMode}) async {
    final hasBudget = budget != null && budget > 0;
    final mode = executionMode ?? 'safe';

    // Pre-check: PCT balance (matches web)
    if (hasBudget) {
      try {
        final balance = await _apiService.getMyPctBalance();
        if (balance < budget) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Insufficient PCT balance ($balance < $budget). Please buy coins first.'),
              backgroundColor: Colors.red.shade800,
            ),
          );
          return;
        }
      } catch (_) {
        // Balance check failed, continue anyway
      }
    }

    setState(() {
      _isProcessing = true;
      _currentStep = 1;
      _processingStage = 0;
      _streamingMessage = '🔌 Connecting to AI...';
      _selectedTemplate = null;
      _generatedCode = null;
      _codeGeneration = null;
      _generationCost = null;
    });

    final generationPrompt = modifiedSummary != null && modifiedSummary.isNotEmpty
        ? 'Based on this refined description: $modifiedSummary\n\nOriginal prompt: $prompt'
        : prompt;

    try {
      // Budget Guard path: use generateWithBudget (matches web handlePromptSubmit)
      if (hasBudget) {
        setState(() => _streamingMessage = '💰 Budget Guard: generating with $budget coins ($mode)...');

        final budgetResult = await _apiService.generateWithBudget(
          generationPrompt,
          budget,
          executionMode: mode,
          maxIterations: 3,
        );

        if (!mounted) return;

        final bgResponse = BudgetGuardResponse.fromJson(budgetResult);
        int coinsUsed = bgResponse.totalCoinsUsed;

        if (bgResponse.success && bgResponse.generation != null) {
          final gen = bgResponse.generation!;

          // Safe mode: never exceed budget
          if (mode == 'safe' && coinsUsed > budget) {
            coinsUsed = budget;
          }

          // Build synthetic template + response for UI
          final analysisData = AnalysisResponse(
            detectedType: gen.contractName,
            confidenceScore: bgResponse.estimation.confidencePercent.round(),
            summary: bgResponse.message,
            features: bgResponse.estimation.featureScores
                .where((f) => f.detected)
                .map((f) => f.label)
                .toList(),
            parameters: {},
            isValid: true,
          );

          setState(() {
            _analysisData = analysisData;
            _generatedCode = gen.code;
            _streamingMessage = null;
            _currentStep = 3;
            _isProcessing = false;
            _generationCost = (coinsUsed: coinsUsed, totalBudget: budget, mode: mode);

            _selectedTemplate = SmartContractTemplate(
              id: 'budget-guard-${DateTime.now().millisecondsSinceEpoch}',
              name: gen.contractName,
              category: 'token',
              version: '0.8.20',
              description: bgResponse.message,
              tags: [],
              baseCode: gen.code,
              imports: [],
              parameters: [],
              complexity: bgResponse.estimation.complexity.name,
              estimatedGasUsage: '~${(gen.code.length * 0.8).round()}',
              auditStatus: 'none',
              matchKeywords: [],
              relatedFeatures: [],
            );
          });

          // Deduct PCT coins
          try {
            await _apiService.deductCoins(coinsUsed, reason: 'contract-generation');
          } catch (_) {}

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '✅ Contract generated! Cost: $coinsUsed/$budget coins ($mode)',
              ),
              backgroundColor: Colors.green.shade800,
            ),
          );
          return;
        } else if (bgResponse.tracker.status == CostTrackerStatus.overBudget) {
          // Over budget in safe mode
          setState(() {
            _isProcessing = false;
            _streamingMessage = null;
            _generationCost = (coinsUsed: coinsUsed, totalBudget: budget, mode: mode);
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('⚠️ Budget exceeded. Used $coinsUsed coins, limit was $budget.'),
              backgroundColor: Colors.orange.shade800,
            ),
          );
          // Deduct partial coins
          if (coinsUsed > 0) {
            try { await _apiService.deductCoins(coinsUsed, reason: 'contract-generation-partial'); } catch (_) {}
          }
          return;
        }
        // If budget guard didn't succeed, fall through to SSE stream
      }

      // Standard SSE streaming path (no budget or budget guard fallback)
      Map<String, dynamic>? completeData;

      await for (final event in _apiService.generateSmartContractStream(generationPrompt)) {
        if (!mounted) return;
        final type = event['type'] as String? ?? '';
        final message = event['message'] as String? ?? '';

        if (type == 'progress') {
          setState(() => _streamingMessage = message);
        } else if (type == 'complete') {
          completeData = event['data'] as Map<String, dynamic>?;
        } else if (type == 'error') {
          throw Exception(message);
        }
      }

      if (!mounted) return;
      if (completeData == null) throw Exception('Stream ended without result');

      final response = CodeGenerationResponse.fromJson(completeData);

      setState(() {
        _codeGeneration = response;
        _analysisData = response.analysis;
        _generatedCode = response.codeGeneration.code;
        _streamingMessage = null;

        if (response.securityAudit != null) {
          _securityAudit = response.securityAudit;
        }

        if (response.codeGeneration.code.isNotEmpty) {
          _selectedTemplate = _buildSyntheticTemplate(response);
          _currentStep = 3;
        } else {
          _currentStep = 2;
        }
        _isProcessing = false;
      });

      if (response.success) {
        if (!mounted) return;
        final savedId = completeData['savedContractId'] as String?;

        // Deduct coins for non-budget-guard generation using local estimation
        if (!hasBudget && _costEstimation != null) {
          final est = _costEstimation!;
          final mid = ((est.estimatedMin + est.estimatedMax) / 2).round();
          final coinsUsed = mid.clamp(est.estimatedMin, est.estimatedMax);
          try { await _apiService.deductCoins(coinsUsed, reason: 'contract-generation'); } catch (_) {}
          setState(() => _generationCost = (coinsUsed: coinsUsed, totalBudget: mid, mode: 'unlimited'));
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '✅ Contract generated in ${response.codeGeneration.totalIterations} iteration(s)!'
              '${savedId != null ? ' (saved)' : ''}',
            ),
            backgroundColor: Colors.green.shade800,
          ),
        );
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '⚠️ Code generated but has compilation issues (${response.codeGeneration.totalIterations} iterations). You can edit it manually.',
            ),
            backgroundColor: Colors.orange.shade800,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isProcessing = false;
        _streamingMessage = null;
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
    return Stack(
      children: [
        // ─── Global Animated Background ───
        const Positioned.fill(child: AnimatedBackground()),
        
        // ─── Main Content ───
        Scaffold(
          backgroundColor: Colors.transparent, // Reveal background
          appBar: AppBar(
            backgroundColor: Colors.transparent, // Glass effect
            elevation: 0,
            title: Row(
              children: [
                const Icon(LucideIcons.zap, color: AppTheme.neonCyan, size: 20),
                const SizedBox(width: 8),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: RichText(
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
                  ),
                ),
              ],
            ),
            actions: [
              // ── Mode Toggle: Simple / Expert ──
              Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildModeTab('⚡', 'Simple', !_isExpertMode, () => _toggleMode(false)),
                    _buildModeTab('🔧', 'Expert', _isExpertMode, () => _toggleMode(true)),
                  ],
                ),
              ),
              IconButton(icon: const Icon(LucideIcons.menu), onPressed: () {}),
            ],
          ),
      body: SafeArea(
        child: Column(
          children: [
            if (_isExpertMode || _currentStep > 0) _buildPipelineStepper(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Step 0: Configuration & Prompt ──
                    if (_currentStep == 0) ...[
                      // Expert-only: Generation Mode Toggle
                      if (_isExpertMode) ...[
                        GenerationModeSelector(
                          mode: _useAIGeneration ? 'ai' : 'template',
                          onChanged: _handleGenerationModeChange,
                        ).animate().fadeIn().slideY(begin: 0.1),
                        const SizedBox(height: 16),
                      ],

                      // Expert-only: AI Model Config
                      if (_isExpertMode && _useAIGeneration) ...[
                        const AIModelConfig().animate().fadeIn().slideY(begin: 0.1, delay: 100.ms),
                        const SizedBox(height: 16),
                      ],

                      // Expert-only: Template Selector
                      if (_isExpertMode && !_useAIGeneration) ...[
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

                      // Expert-only: Roles Manager
                      if (_isExpertMode) ...[
                        const RolesManager().animate().fadeIn().slideY(begin: 0.1, delay: 200.ms),
                        const SizedBox(height: 16),
                      ],

                      PromptInput(
                        onSubmit: _isExpertMode
                            ? _handlePromptSubmit
                            : (prompt, {modifiedSummary, budget, executionMode}) => _handleAIGeneration(prompt, modifiedSummary: modifiedSummary, budget: budget, executionMode: executionMode),
                        onAnalyze: _isExpertMode ? _handleAnalyze : null,
                        onReanalyze: _isExpertMode ? _handleReanalyze : null,
                        analysisResult: _isExpertMode ? _analysisData : null,
                        isAnalyzing: _isProcessing && _analysisData == null,
                        isGenerating: _isProcessing && (_isExpertMode ? _analysisData != null : true),
                        isExpertMode: _isExpertMode,
                        onCostEstimated: (est) => setState(() => _costEstimation = est),
                        generationCost: _generationCost,
                      ).animate().fadeIn().slideY(begin: 0.1, delay: _isExpertMode ? 300.ms : 100.ms),
                    ],

                    // ── AI Progress Overlay (Simple Mode) ──
                    if (_isProcessing && !_isExpertMode && _currentStep > 0) ...[
                      _buildAIProgressOverlay(),
                    ],

                    // ── Processing indicator (expert only) ──
                    if (_currentStep > 0 && _isExpertMode) ...[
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

                      // Success Celebration Card
                      if (!_isProcessing) _buildSuccessCard(),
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

                      // AI Generation Info Card (expert only)
                      if (_codeGeneration != null && _isExpertMode) ...[
                        _buildAIGenerationInfoCard(),
                        const SizedBox(height: 16),
                      ],

                      // Expert-only panels
                      if (_isExpertMode) ...[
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
                      ],

                      // Security Audit (both modes — simplified in Simple)
                      SecurityAuditPanel(
                        code: _generatedCode,
                        contractName: _selectedTemplate?.name,
                        initialAudit: _securityAudit,
                        onAuditComplete: (result) {
                          setState(() => _securityAudit = result);
                        },
                        isExpertMode: _isExpertMode,
                      ).animate().fadeIn(),

                      // Expert-only: Simulation panel
                      if (_isExpertMode) ...[
                        const SizedBox(height: 12),
                        SimulationPanel(
                          code: _generatedCode,
                          contractName: _selectedTemplate?.name,
                        ).animate().fadeIn(),
                      ],
                    ],

                    // ── Step 4: Deploy ──
                    if (_currentStep >= 4 && _generatedCode != null && _codeGeneration != null) ...[
                      const SizedBox(height: 20),
                      DeploymentPanel(
                        code: _generatedCode!,
                        abi: _codeGeneration!.codeGeneration.compilation.abi,
                        bytecode: _codeGeneration!.codeGeneration.compilation.bytecode,
                        contractName: _codeGeneration!.codeGeneration.blueprint.contractName,
                      ),
                    ],

                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
      ],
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

  Widget _buildModeTab(String icon, String label, bool isActive, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: 300.ms,
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isActive ? AppTheme.neonCyan.withValues(alpha: 0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: isActive
              ? Border.all(color: AppTheme.neonCyan.withValues(alpha: 0.5))
              : Border.all(color: Colors.transparent),
          boxShadow: [
            BoxShadow(
              color: isActive
                  ? AppTheme.neonCyan.withValues(alpha: 0.2)
                  : Colors.transparent,
              blurRadius: isActive ? 12 : 0,
              spreadRadius: isActive ? 1 : 0,
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(icon, style: const TextStyle(fontSize: 14)), // Slightly larger icon
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: isActive ? AppTheme.neonCyan : Colors.white54,
                fontSize: 12,
                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Enhanced Pipeline Stepper ───
  Widget _buildPipelineStepper() {
    return Container(
      height: 56,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.3),
        border: Border(
          bottom: BorderSide(
            color: AppTheme.neonCyan.withValues(alpha: 0.1),
          ),
        ),
      ),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _steps.length * 2 - 1, // steps + connectors
        itemBuilder: (context, index) {
          // Connector line
          if (index.isOdd) {
            final stepIndex = index ~/ 2;
            final isCompleted = stepIndex < _currentStep;
            return Container(
              width: 28,
              alignment: Alignment.center,
              child: AnimatedContainer(
                duration: 500.ms,
                height: 2,
                width: 28,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(1),
                  gradient: isCompleted
                      ? const LinearGradient(
                          colors: [AppTheme.neonCyan, AppTheme.neonPurple],
                        )
                      : null,
                  color: isCompleted ? null : Colors.white.withValues(alpha: 0.08),
                ),
              ),
            );
          }

          // Step indicator
          final stepIndex = index ~/ 2;
          final isCompleted = stepIndex < _currentStep;
          final isCurrent = stepIndex == _currentStep;

          return GestureDetector(
            onTap: isCompleted ? () => setState(() => _currentStep = stepIndex) : null,
            child: Row(
              children: [
                AnimatedContainer(
                  duration: 400.ms,
                  curve: Curves.easeOutCubic,
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: (isCompleted || isCurrent)
                        ? const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [AppTheme.neonCyan, AppTheme.neonPurple],
                          )
                        : null,
                    color: (isCompleted || isCurrent) ? null : Colors.white.withValues(alpha: 0.05),
                    border: Border.all(
                      color: (isCompleted || isCurrent)
                          ? Colors.transparent
                          : Colors.white.withValues(alpha: 0.15),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: isCurrent
                            ? AppTheme.neonCyan.withValues(alpha: 0.4)
                            : Colors.transparent,
                        blurRadius: isCurrent ? 12 : 0,
                        spreadRadius: isCurrent ? 1 : 0,
                      ),
                    ],
                  ),
                  child: isCompleted
                      ? const Icon(Icons.check_rounded, size: 14, color: Colors.white)
                      : Center(
                          child: Text(
                            '${stepIndex + 1}',
                            style: TextStyle(
                              fontSize: 10,
                              color: isCurrent ? Colors.white : Colors.white38,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                ),
                const SizedBox(width: 6),
                Text(
                  _steps[stepIndex],
                  style: TextStyle(
                    color: isCompleted
                        ? AppTheme.neonCyan
                        : isCurrent
                            ? Colors.white
                            : Colors.white38,
                    fontSize: 11,
                    fontWeight: isCurrent ? FontWeight.bold : FontWeight.w500,
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // ─── Processing Stage Timer ───
  void _startProcessingStages() {
    Future.doWhile(() async {
      await Future.delayed(const Duration(milliseconds: 2500));
      if (!mounted || !_isProcessing) return false;
      setState(() {
        _processingStage = (_processingStage + 1) % _processingStages.length;
      });
      return _isProcessing;
    });
  }

  // ─── Enhancement 1: Animated AI Progress Overlay ───
  Widget _buildAIProgressOverlay() {
    return SizedBox(
      width: double.infinity,
      child: AnimatedBuilder(
        animation: _pulseController,
        builder: (context, child) {
          final pulse = _pulseController.value;
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 24),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppTheme.neonCyan.withValues(alpha: 0.03 + pulse * 0.04),
                  AppTheme.neonPurple.withValues(alpha: 0.03 + pulse * 0.04),
                ],
              ),
              border: Border.all(
                color: AppTheme.neonCyan.withValues(alpha: 0.1 + pulse * 0.1),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Pulsing AI Ring
                SizedBox(
                  width: 100,
                  height: 100,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Outer glow ring
                      Container(
                        width: 90 + pulse * 10,
                        height: 90 + pulse * 10,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppTheme.neonCyan.withValues(alpha: 0.15 + pulse * 0.15),
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.neonCyan.withValues(alpha: 0.1 + pulse * 0.15),
                              blurRadius: 20 + pulse * 10,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                      ),
                      // Inner gradient ring
                      SizedBox(
                        width: 64,
                        height: 64,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          valueColor: AlwaysStoppedAnimation(
                            Color.lerp(AppTheme.neonCyan, AppTheme.neonPurple, pulse)!,
                          ),
                        ),
                      ),
                      // Center icon
                      Icon(
                        LucideIcons.sparkles,
                        color: AppTheme.neonCyan.withValues(alpha: 0.7 + pulse * 0.3),
                        size: 26,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                // Animated status text
                AnimatedSwitcher(
                  duration: 400.ms,
                  transitionBuilder: (child, animation) {
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.3),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    );
                  },
                  child: Text(
                    _streamingMessage ?? _processingStages[_processingStage],
                    key: ValueKey(_streamingMessage ?? _processingStage.toString()),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'This usually takes 15-30 seconds',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.4),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // ─── Enhancement 2: Success Celebration Card ───
  Widget _buildSuccessCard() {
    if (_codeGeneration == null || !_codeGeneration!.success) return const SizedBox.shrink();
    final cg = _codeGeneration!;
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.neonGreen.withValues(alpha: 0.08),
            AppTheme.neonCyan.withValues(alpha: 0.05),
          ],
        ),
        border: Border.all(
          color: AppTheme.neonGreen.withValues(alpha: 0.25),
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.neonGreen.withValues(alpha: 0.05),
            blurRadius: 20,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        children: [
          // Header with animated check
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [AppTheme.neonGreen, AppTheme.neonCyan],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.neonGreen.withValues(alpha: 0.3),
                      blurRadius: 12,
                    ),
                  ],
                ),
                child: const Icon(Icons.check_rounded, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Contract Ready! 🎉',
                      style: TextStyle(
                        color: AppTheme.neonGreen,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Your smart contract has been generated and compiled',
                      style: TextStyle(color: Colors.white54, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Stats Row
          Row(
            children: [
              _buildStatChip(
                Icons.loop_rounded,
                '${cg.codeGeneration.totalIterations}',
                'Iterations',
                AppTheme.neonCyan,
              ),
              const SizedBox(width: 8),
              _buildStatChip(
                Icons.timer_outlined,
                '${(cg.totalTime / 1000).toStringAsFixed(1)}s',
                'Time',
                AppTheme.neonPurple,
              ),
              const SizedBox(width: 8),
              _buildStatChip(
                Icons.code_rounded,
                '${_generatedCode?.split('\n').length ?? 0}',
                'Lines',
                AppTheme.neonGreen,
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Quick Actions
          Row(
            children: [
              Expanded(
                child: _buildQuickActionBtn(
                  Icons.copy_rounded,
                  'Copy Code',
                  () {
                    if (_generatedCode != null) {
                      Clipboard.setData(ClipboardData(text: _generatedCode!));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Code copied!'), backgroundColor: Colors.green),
                      );
                    }
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildQuickActionBtn(
                  Icons.shield_outlined,
                  'Audit',
                  () => setState(() => _currentStep = 3),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildQuickActionBtn(
                  Icons.rocket_launch_outlined,
                  'Deploy',
                  () => setState(() => _currentStep = 4),
                ),
              ),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(duration: 500.ms).slideY(begin: 0.2, end: 0);
  }

  Widget _buildStatChip(IconData icon, String value, String label, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.15)),
        ),
        child: Column(
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.4),
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActionBtn(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: Column(
          children: [
            Icon(icon, size: 16, color: AppTheme.neonCyan),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}
