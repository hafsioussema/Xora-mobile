import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:promptchain_mobile/theme/app_theme.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:promptchain_mobile/services/api_service.dart';
import 'package:promptchain_mobile/models/analysis_response_model.dart';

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
  
  // Pipeline steps
  final List<String> _steps = ['Intent', 'Template', 'Generate', 'Security', 'Deploy'];
  
  final ApiService _apiService = ApiService();

  void _handlePromptSubmit(String prompt) async {
    setState(() {
      _isProcessing = true;
      _currentStep = 1;
    });

    await Future.delayed(2.seconds);
    if (!mounted) return;
    setState(() => _currentStep = 2);
    
    await Future.delayed(4.seconds);
    if (!mounted) return;
    setState(() => _currentStep = 3);
    
    await Future.delayed(3.seconds);
    if (!mounted) return;
    setState(() {
      _currentStep = 4;
      _isProcessing = false;
    });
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
                      PromptInput(
                        onSubmit: _handlePromptSubmit,
                        onAnalyze: _handleAnalyze,
                        onReanalyze: _handleReanalyze,
                        analysisResult: _analysisData,
                        isAnalyzing: _isProcessing,
                      ),
                    ],

                    // Step 1-4: Processing & Results
                    if (_currentStep > 0) ...[
                      AgentOrchestrator(isActive: _isProcessing),
                      
                      if (_currentStep >= 2) ...[
                        const SizedBox(height: 20),
                        const CodePreview(
                          code: "// 🤖 AI-Generated Smart Contract\npragma solidity ^0.8.20;\n\nimport \"@openzeppelin/contracts/token/ERC20/ERC20.sol\";\nimport \"@openzeppelin/contracts/access/Ownable.sol\";\n\ncontract PromptToken is ERC20, Ownable {\n    constructor() ERC20(\"PromptToken\", \"PCT\") {\n        _mint(msg.sender, 1000000 * 10**18);\n    }\n}"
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
