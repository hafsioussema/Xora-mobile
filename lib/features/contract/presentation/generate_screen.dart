import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:promptchain_mobile/theme/app_theme.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:promptchain_mobile/services/api_service.dart';
import 'package:promptchain_mobile/models/analysis_response_model.dart';
import 'package:promptchain_mobile/models/template.model.dart';
import 'package:promptchain_mobile/features/contract_generation/widgets/template_preview_card.dart';
import 'package:promptchain_mobile/features/contract_generation/widgets/dynamic_form.dart';

// Components
import 'components/ai_model_config.dart';
import 'components/roles_manager.dart';
import 'components/template_selector.dart';
import 'components/prompt_input.dart';
import 'components/agent_orchestrator.dart';
import 'components/code_preview.dart';
import 'components/simulation_panel.dart';
import 'components/security_gates.dart';
import 'components/reliability_score.dart';
import 'components/optimizer_panel.dart';

class GenerateScreen extends StatefulWidget {
  const GenerateScreen({super.key});

  @override
  State<GenerateScreen> createState() => _GenerateScreenState();
}

class _GenerateScreenState extends State<GenerateScreen> {
  int _currentStep = 0;
  bool _isProcessing = false;
  AnalysisResponse? _analysisData;
  SmartContractTemplate? _selectedTemplate;
  List<String> _foundParameters = [];
  String? _generatedCode;
  
  // Pipeline steps
  final List<String> _steps = ['Intent', 'Template', 'Generate', 'Security', 'Deploy'];
  
  final ApiService _apiService = ApiService();

  void _handlePromptSubmit(String prompt) async {
    setState(() {
      _isProcessing = true;
    });

    try {
      // 1. Analyze if not already done
      if (_analysisData == null) {
         final result = await _apiService.analyzeIntent(prompt);
         _analysisData = AnalysisResponse.fromJson(result);
      }

      // 2. Select Template
      final selectionResult = await _apiService.selectTemplate(_analysisData!.toJson());
      final templateData = await _apiService.getTemplateById(selectionResult['templateId']);
      
      setState(() {
        _selectedTemplate = SmartContractTemplate.fromJson(templateData);
        _foundParameters = List<String>.from(selectionResult['foundParameters'] ?? []);
        _currentStep = 1; // Move to Template Step
        _isProcessing = false;
      });
      
    } catch (e) {
      if (!mounted) return;
      setState(() => _isProcessing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to process request: $e')),
      );
    }
  }

  void _handleContractGeneration(Map<String, dynamic> params) async {
    if (_selectedTemplate == null) return;
    
    setState(() => _isProcessing = true);
    
    try {
      final result = await _apiService.fillTemplate(_selectedTemplate!.id, params);
      
      setState(() {
        _generatedCode = result['filledCode'];
        _currentStep = 2; // Move to Generate/Preview Step
        _isProcessing = false;
      });
      
      // Auto-advance removed to allow code review
      
    } catch (e) {
      if (!mounted) return;
      setState(() => _isProcessing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Generation failed: $e')),
      );
    }
  }

  void _handleAnalyze(String prompt) async {
    // Analyze smart contract intent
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

  void _handleReanalyze(String prompt, String modifiedSummary) async {
    // Preserve structure consistency by passing previous analysis
    setState(() => _isProcessing = true);
    
    try {
      // Build re-analysis prompt with previous structure
      final previousStructure = _analysisData != null ? '''
PREVIOUS ANALYSIS STRUCTURE TO MAINTAIN:
- Detected Type: ${_analysisData!.detectedType}
- Features: ${_analysisData!.features.join(', ')}
- Parameters Keys: ${_analysisData!.parameters.keys.join(', ')}
- Risks: ${_analysisData!.risks.join(', ')}

IMPORTANT: Keep the EXACT same structure, only update values based on the new description.
Use the SAME parameter key names: ${_analysisData!.parameters.keys.map((k) => '"$k"').join(', ')}''' : '';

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
      
      // Call API to re-analyze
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
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold, fontFamily: 'SpaceGrotesk'),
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
                    // Step 0: Initial Configuration
                    if (_currentStep == 0) ...[
                      const AIModelConfig().animate().fadeIn().slideY(begin: 0.1),
                      const SizedBox(height: 20),
                      const TemplateSelector().animate().fadeIn().slideY(begin: 0.1, delay: 100.ms),
                      const SizedBox(height: 20),
                      const RolesManager().animate().fadeIn().slideY(begin: 0.1, delay: 200.ms),
                      const SizedBox(height: 20),
                      const SizedBox(height: 20),
                      PromptInput(
                        onSubmit: _handlePromptSubmit,
                        onAnalyze: _handleAnalyze,
                        onReanalyze: _handleReanalyze,
                        analysisResult: _analysisData,
                        isAnalyzing: _isProcessing,
                      ),
                    ],

                    // Step 1: Template Selection & Parameters
                    if (_currentStep == 1 && _selectedTemplate != null) ...[
                      TemplatePreviewCard(template: _selectedTemplate!),
                      const SizedBox(height: 16),
                      DynamicForm(
                        template: _selectedTemplate!,
                        foundParameters: _foundParameters,
                        onSubmit: _handleContractGeneration,
                        isLoading: _isProcessing,
                      ),
                    ],

                    // Step 1-4: Processing & Results
                    if (_currentStep > 0) ...[
                      AgentOrchestrator(isActive: _isProcessing),
                      
                      if (_currentStep >= 2) ...[
                        const SizedBox(height: 20),
                        CodePreview(
                          code: _generatedCode ?? "// Error generation code",
                        ).animate().fadeIn(),
                      ],
                      
                      // Manual Advance to Security
                      if (_currentStep == 2) ...[
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () {
                              setState(() => _currentStep = 3);
                              // Auto-run simulation when entering security step
                              Future.delayed(3.seconds, () {
                                if (mounted) setState(() => _currentStep = 4);
                              });
                            },
                            icon: const Icon(LucideIcons.shieldCheck),
                            label: const Text('Run Security Audit'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.neonCyan.withOpacity(0.1),
                              foregroundColor: AppTheme.neonCyan,
                              side: const BorderSide(color: AppTheme.neonCyan),
                              padding: const EdgeInsets.symmetric(vertical: 16),
                            ),
                          ),
                        ).animate().fadeIn(),
                      ],

                      if (_currentStep >= 3) ...[
                        const SizedBox(height: 20),
                        ReliabilityScore(score: _currentStep == 4 ? 96 : 45).animate().fadeIn(),
                        const SizedBox(height: 12),
                        SecurityGates(passedGates: _currentStep == 4 ? 6 : 2).animate().fadeIn(),
                        const SizedBox(height: 12),
                        const OptimizerPanel().animate().fadeIn(),
                        const SizedBox(height: 12),
                        const SimulationPanel().animate().fadeIn(),
                      ],
                      
                      if (_currentStep == 4) ...[
                        const SizedBox(height: 30),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () {},
                            icon: const Icon(LucideIcons.rocket),
                            label: const Text('Deploy to Mainnet'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.neonCyan,
                              foregroundColor: Colors.black,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                          ),
                        ).animate().fadeIn().scale(),
                      ]
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPipelineStepper() {
    return Container(
      height: 50,
      width: double.infinity,
      padding: const EdgeInsets.only(left: 16, top: 8, bottom: 8),
      color: Colors.black.withOpacity(0.2),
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
          return Row(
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
                    : Center(child: Text('${index + 1}', style: TextStyle(
                        fontSize: 10, 
                        color: isCurrent ? Colors.black : Colors.white54,
                        fontWeight: FontWeight.bold
                      ))),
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
          );
        },
      ),
    );
  }
}
