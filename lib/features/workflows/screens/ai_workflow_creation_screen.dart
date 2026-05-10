import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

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

class _AiWorkflowCreationScreenState extends State<AiWorkflowCreationScreen>
    with WidgetsBindingObserver {
  final WorkflowRepository _repository = WorkflowRepository();
  final TextEditingController _promptController = TextEditingController();
  final TextEditingController _apiKeyController = TextEditingController();
  static const FlutterSecureStorage _secureStorage = FlutterSecureStorage();

  Timer? _estimateDebounce;

  bool _isEstimating = false;
  bool _isGenerating = false;
  bool _isCreating = false;
  bool _isLoadingModels = false;
  bool _rememberApiKey = false;
  bool _isGithubConnecting = false;
  bool _githubConnected = false;
  String? _githubLogin;

  String _billingMode = 'pct';
  String _selectedProvider = 'gemini';
  String? _selectedModel;
  List<Map<String, String>> _availableModels = [];

  String? _error;
  int? _estimatedPct;
  int? _currentBalance;

  Map<String, dynamic>? _generatedWorkflow;
  String _suggestedName = '';
  String _explanation = '';

  static const List<Map<String, String>> _providerOptions = [
    {'id': 'gemini', 'label': 'Gemini'},
    {'id': 'openai', 'label': 'OpenAI'},
    {'id': 'anthropic', 'label': 'Claude'},
    {'id': 'github', 'label': 'GitHub Copilot'},
  ];

  static const List<String> _suggestions = [
    'Create a customer support workflow that classifies incoming messages, searches a knowledge base, and escalates urgent issues.',
    'Build a lead qualification flow that captures webhook payloads, enriches lead company data, and routes high intent leads to sales.',
    'Generate an onboarding workflow that sends welcome messages, provisions user accounts, and notifies managers when complete.',
    'Create a monitoring flow that checks API health every 5 minutes and pushes incident alerts to chat.',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _promptController.addListener(_onPromptChanged);
    _apiKeyController.addListener(_onApiKeyChanged);
    _loadStoredApiKey();
    _refreshGithubStatus();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _estimateDebounce?.cancel();
    _promptController.removeListener(_onPromptChanged);
    _apiKeyController.removeListener(_onApiKeyChanged);
    _promptController.dispose();
    _apiKeyController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _isByokMode &&
        _isGithubProvider) {
      _refreshGithubStatus();
    }
    super.didChangeAppLifecycleState(state);
  }

  Future<void> _loadStoredApiKey() async {
    if (_isGithubProvider) {
      if (!mounted) return;
      setState(() {
        _apiKeyController.clear();
        _rememberApiKey = false;
      });
      return;
    }

    try {
      final key = await _secureStorage.read(key: _apiKeyStorageKey);
      if (!mounted) return;
      if (key != null && key.isNotEmpty) {
        setState(() {
          _apiKeyController.text = key;
          _rememberApiKey = true;
        });
      } else {
        setState(() {
          _apiKeyController.clear();
          _rememberApiKey = false;
        });
      }
    } catch (_) {
      // Best effort only
    }
  }

  Future<void> _refreshGithubStatus() async {
    try {
      final status = await _repository.getGithubConnectionStatus();
      if (!mounted) return;
      setState(() {
        _githubConnected = status['connected'] == true;
        _githubLogin = status['login']?.toString();
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _githubConnected = false;
        _githubLogin = null;
      });
    }
  }

  String get _apiKeyStorageKey => 'ai_byok_api_key_$_selectedProvider';

  bool get _isByokMode => _billingMode == 'byok';
  bool get _isGithubProvider => _selectedProvider == 'github';

  void _onPromptChanged() {
    if (mounted) {
      setState(() {});
    }

    if (_isByokMode) return;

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

  void _onApiKeyChanged() {
    if (!_isByokMode || !mounted) return;
    setState(() {});
  }

  String _mapUiErrorMessage(Object error) {
    final raw = error.toString();
    final normalized = raw.toLowerCase();

    if (normalized.contains('invalid_api_key') ||
        normalized.contains('provider authentication failed') ||
        normalized.contains('api authentication failed')) {
      return 'Invalid API key. Please verify the key and provider permissions.';
    }
    if (normalized.contains('model_not_available') ||
        normalized.contains('selected model is unavailable')) {
      return 'This model is not available for your API key. Try another model.';
    }
    if (normalized.contains('provider_rate_limit') ||
        normalized.contains('rate limit')) {
      return 'Rate limit reached. Please wait a bit and retry.';
    }
    if (normalized.contains('no_github_models_available_now')) {
      return 'No GitHub models are currently available for your account. Please retry later.';
    }
    if (normalized.contains('provider_quota_exceeded') ||
        normalized.contains('quota exceeded')) {
      return 'Provider quota exceeded. Top up quota or use another provider.';
    }
    if (normalized.contains('provider_unavailable') ||
        normalized.contains('temporarily unavailable')) {
      return 'Provider is temporarily unavailable. Please retry shortly.';
    }
    if (normalized.contains('github_oauth_required')) {
      return 'Connect GitHub Copilot first, then load models.';
    }
    if (normalized.contains('provider_permission_denied') ||
        normalized.contains('models:read')) {
      return 'GitHub permission missing (models:read). Reconnect and approve access.';
    }
    if (normalized.contains('provider_request_invalid')) {
      return 'Invalid request sent to provider. Check provider/model selection.';
    }

    return raw;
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
      if (mounted) {
        setState(() {
          _isEstimating = false;
        });
      }
    }
  }

  Future<void> _generate() async {
    final prompt = _promptController.text.trim();
    if (prompt.isEmpty || _isGenerating) return;

    final apiKey = _apiKeyController.text.trim();
    if (_isByokMode) {
      if (_isGithubProvider && !_githubConnected) {
        setState(() {
          _error =
              'Connect GitHub Copilot first to generate with this provider.';
        });
        return;
      }
      if (_selectedModel == null || _selectedModel!.isEmpty) {
        setState(() {
          _error = 'Please load and select a model for BYOK mode.';
        });
        return;
      }
      if (!_isGithubProvider && apiKey.isEmpty) {
        setState(() {
          _error = 'Please enter your API key for BYOK mode.';
        });
        return;
      }
    }

    setState(() {
      _isGenerating = true;
      _error = null;
      _generatedWorkflow = null;
      _explanation = '';
      _suggestedName = '';
    });

    try {
      if (!_isByokMode) {
        final estimate = await _repository.estimatePricing(
          feature: 'workflow-generation',
          signal: prompt,
        );

        final canAfford = estimate['canAffordMinimum'] == true;
        final estimatedPct = (estimate['estimatedPct'] as num?)?.toInt() ?? 0;
        final currentBalance =
            (estimate['currentBalance'] as num?)?.toInt() ?? 0;

        setState(() {
          _estimatedPct = estimatedPct;
          _currentBalance = currentBalance;
        });

        if (!canAfford) {
          setState(() {
            _error =
                'Insufficient PCT balance: $currentBalance available, ${(estimate['minimumPct'] as num?)?.toInt() ?? estimatedPct} minimum required.';
          });

          if (!mounted) return;

          await BuyCoinsSheet.show(
            context,
            currentBalance: _currentBalance ?? 0,
            onPurchaseComplete: (amount) => _estimate(prompt),
          );
          return;
        }
      }

      final response = await _repository.aiGenerateWorkflow(
        prompt: prompt,
        billingMode: _billingMode,
        provider: _isByokMode ? _selectedProvider : null,
        model: _isByokMode ? _selectedModel : null,
        apiKey: _isByokMode && !_isGithubProvider ? apiKey : null,
      );
      final workflow = response['workflow'];
      if (workflow is! Map<String, dynamic>) {
        throw Exception('Invalid AI workflow payload');
      }

      if (_isByokMode && !_isGithubProvider) {
        if (_rememberApiKey) {
          await _secureStorage.write(key: _apiKeyStorageKey, value: apiKey);
        } else {
          await _secureStorage.delete(key: _apiKeyStorageKey);
        }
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
        _error = _mapUiErrorMessage(e);
      });
    } finally {
      if (mounted) {
        setState(() {
          _isGenerating = false;
        });
      }
    }
  }

  Future<void> _loadModels() async {
    final apiKey = _apiKeyController.text.trim();
    if (!_isGithubProvider && apiKey.isEmpty) {
      setState(() {
        _error = 'Please enter your API key first.';
      });
      return;
    }

    if (_isGithubProvider && !_githubConnected) {
      setState(() {
        _error = 'Connect GitHub Copilot first to load models.';
      });
      return;
    }

    setState(() {
      _isLoadingModels = true;
      _error = null;
      _availableModels = [];
      _selectedModel = null;
    });

    try {
      final response = await _repository.fetchAiProviderModels(
        provider: _selectedProvider,
        apiKey: _isGithubProvider ? null : apiKey,
      );

      final modelsRaw = response['models'];
      final defaultModel = response['defaultModel']?.toString();

      if (modelsRaw is! List) {
        throw Exception('Invalid model list returned by server');
      }

      final parsed = modelsRaw
          .map<Map<String, String>>((entry) {
            if (entry is Map) {
              final id = (entry['id'] ?? '').toString();
              final displayName = (entry['displayName'] ?? id).toString();
              return {'id': id, 'displayName': displayName};
            }
            return {'id': '', 'displayName': ''};
          })
          .where((m) => (m['id'] ?? '').isNotEmpty)
          .toList();

      if (!mounted) return;
      setState(() {
        _availableModels = parsed;
        _selectedModel = parsed.any((m) => m['id'] == defaultModel)
            ? defaultModel
            : (parsed.isNotEmpty ? parsed.first['id'] : null);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = _mapUiErrorMessage(e);
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingModels = false;
        });
      }
    }
  }

  Future<void> _connectGithubCopilot() async {
    setState(() {
      _isGithubConnecting = true;
      _error = null;
    });

    try {
      final authUrl = await _repository.getGithubAuthorizeUrl();

      final uri = Uri.parse(authUrl);
      final canLaunch = await canLaunchUrl(uri);
      if (!canLaunch) {
        throw Exception('Cannot open GitHub authorization URL on this device');
      }

      final launched =
          await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched) {
        throw Exception('Failed to launch GitHub authorization in browser');
      }

      if (!mounted) return;
      setState(() {
        _error =
            'Complete GitHub approval in your browser, then return to app.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = _mapUiErrorMessage(e);
      });
    } finally {
      if (mounted) {
        setState(() {
          _isGithubConnecting = false;
        });
      }
    }
  }

  Future<void> _disconnectGithubCopilot() async {
    try {
      await _repository.disconnectGithub();
      if (!mounted) return;
      setState(() {
        _githubConnected = false;
        _githubLogin = null;
        _availableModels = [];
        _selectedModel = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = _mapUiErrorMessage(e);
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
        'isActive': false,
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
        _error = _mapUiErrorMessage(e);
      });
    } finally {
      if (mounted) {
        setState(() {
          _isCreating = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final canGenerate = _promptController.text.trim().isNotEmpty &&
        !_isGenerating &&
        (!_isByokMode ||
            ((_isGithubProvider
                    ? _githubConnected
                    : _apiKeyController.text.trim().isNotEmpty) &&
                _selectedModel != null &&
                _selectedModel!.isNotEmpty));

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
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            _buildModeChip('pct', 'PCT Billing'),
                            const SizedBox(width: 8),
                            _buildModeChip('byok', 'BYOK'),
                          ],
                        ),
                        if (_isByokMode) ...[
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  initialValue: _selectedProvider,
                                  dropdownColor: AppTheme.bgSecondary,
                                  style: const TextStyle(
                                    color: AppTheme.textPrimary,
                                    fontSize: 12,
                                  ),
                                  decoration: InputDecoration(
                                    labelText: 'Provider',
                                    labelStyle: const TextStyle(
                                      color: AppTheme.textTertiary,
                                      fontSize: 11,
                                    ),
                                    filled: true,
                                    fillColor: AppTheme.glassBg,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                      borderSide: const BorderSide(
                                          color: AppTheme.glassBorder),
                                    ),
                                  ),
                                  items: _providerOptions
                                      .map((provider) => DropdownMenuItem(
                                            value: provider['id'],
                                            child: Text(provider['label']!),
                                          ))
                                      .toList(),
                                  onChanged: (value) async {
                                    if (value == null) return;
                                    setState(() {
                                      _selectedProvider = value;
                                      _availableModels = [];
                                      _selectedModel = null;
                                      _error = null;
                                    });
                                    await _loadStoredApiKey();
                                    if (_selectedProvider == 'github') {
                                      await _refreshGithubStatus();
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (_isGithubProvider)
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: (_isGithubConnecting ||
                                            _isGenerating ||
                                            _isCreating)
                                        ? null
                                        : (_githubConnected
                                            ? _disconnectGithubCopilot
                                            : _connectGithubCopilot),
                                    style: OutlinedButton.styleFrom(
                                      side: BorderSide(
                                        color: _githubConnected
                                            ? AppTheme.neonGreen
                                                .withValues(alpha: 0.45)
                                            : AppTheme.glassBorder,
                                      ),
                                      foregroundColor: _githubConnected
                                          ? AppTheme.neonGreen
                                          : AppTheme.textPrimary,
                                    ),
                                    child: Text(
                                      _isGithubConnecting
                                          ? 'Redirecting...'
                                          : (_githubConnected
                                              ? 'Connected${_githubLogin != null ? ' (@$_githubLogin)' : ''} • Disconnect'
                                              : 'Connect GitHub Copilot'),
                                    ),
                                  ),
                                ),
                              ],
                            )
                          else
                            TextField(
                              controller: _apiKeyController,
                              obscureText: true,
                              style:
                                  const TextStyle(color: AppTheme.textPrimary),
                              decoration: InputDecoration(
                                hintText:
                                    'Enter your ${_selectedProvider.toUpperCase()} API key',
                                hintStyle: const TextStyle(
                                    color: AppTheme.textTertiary, fontSize: 11),
                                filled: true,
                                fillColor: AppTheme.glassBg,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: const BorderSide(
                                      color: AppTheme.glassBorder),
                                ),
                              ),
                            ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed:
                                      _isLoadingModels ? null : _loadModels,
                                  style: OutlinedButton.styleFrom(
                                    side: const BorderSide(
                                        color: AppTheme.glassBorder),
                                    foregroundColor: AppTheme.textPrimary,
                                  ),
                                  child: Text(_isLoadingModels
                                      ? 'Loading models...'
                                      : 'Load Models'),
                                ),
                              ),
                            ],
                          ),
                          if (_availableModels.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            DropdownButtonFormField<String>(
                              initialValue: _selectedModel,
                              dropdownColor: AppTheme.bgSecondary,
                              style: const TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 12,
                              ),
                              decoration: InputDecoration(
                                labelText: 'Model',
                                labelStyle: const TextStyle(
                                  color: AppTheme.textTertiary,
                                  fontSize: 11,
                                ),
                                filled: true,
                                fillColor: AppTheme.glassBg,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: const BorderSide(
                                      color: AppTheme.glassBorder),
                                ),
                              ),
                              items: _availableModels
                                  .map(
                                    (m) => DropdownMenuItem(
                                      value: m['id'],
                                      child: Text(
                                          m['displayName'] ?? m['id'] ?? ''),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) {
                                setState(() {
                                  _selectedModel = value;
                                });
                              },
                            ),
                          ],
                          if (!_isGithubProvider) ...[
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Checkbox(
                                  value: _rememberApiKey,
                                  onChanged: (value) async {
                                    final remember = value ?? false;
                                    setState(() {
                                      _rememberApiKey = remember;
                                    });
                                    if (!remember) {
                                      await _secureStorage.delete(
                                          key: _apiKeyStorageKey);
                                    }
                                  },
                                  activeColor: AppTheme.neonCyan,
                                ),
                                const Expanded(
                                  child: Text(
                                    'Remember API key on this device',
                                    style: TextStyle(
                                      color: AppTheme.textSecondary,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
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
                          _isByokMode
                              ? (_isGithubProvider
                                  ? 'GitHub Copilot OAuth mode: no PCT charge is applied.'
                                  : 'BYOK mode: no PCT charge is applied.')
                              : _isEstimating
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
                      borderColor: AppTheme.errorColor.withValues(alpha: 0.35),
                      backgroundColor:
                          AppTheme.errorColor.withValues(alpha: 0.08),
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

  Widget _buildModeChip(String mode, String label) {
    final selected = _billingMode == mode;
    return GestureDetector(
      onTap: () {
        setState(() {
          _billingMode = mode;
          _error = null;
          _estimateDebounce?.cancel();
          if (_billingMode == 'pct') {
            _availableModels = [];
            _selectedModel = null;
            final prompt = _promptController.text.trim();
            if (prompt.isNotEmpty) {
              _estimate(prompt);
            }
          } else {
            _estimatedPct = null;
            if (_isGithubProvider) {
              _refreshGithubStatus();
            }
          }
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? AppTheme.neonCyan.withValues(alpha: 0.18)
              : AppTheme.glassBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? AppTheme.neonCyan : AppTheme.glassBorder,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? AppTheme.neonCyan : AppTheme.textSecondary,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
