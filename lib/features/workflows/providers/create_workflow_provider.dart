import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/template_model.dart';
import '../models/workflow_model.dart';
import '../repositories/workflow_repository.dart';
import 'workflow_providers.dart';

/// State class for the creation wizard — supports Telegram, WhatsApp and Discord
class CreateWorkflowState {
  final int currentStep;
  final bool isLoading;
  final String? error;
  final List<TemplateModel> templates;

  // Form Data
  final String name;
  final String triggerType; // 'telegram' | 'whatsapp' | 'discord'
  final String? templateId;
  final String prompt;
  final Map<String, dynamic> metadata;
  final bool googleSheetsConnected;
  final bool gmailConnected;
  final bool googleCalendarConnected;

  // Platform-specific credentials
  final String telegramToken;
  final String twilioAccountSid;
  final String twilioAuthToken;
  final String whatsappNumber;
  final String discordBotToken;
  final String discordApplicationId;
  final String discordPublicKey;
  final List<File> selectedFiles;

  CreateWorkflowState({
    this.currentStep = 0,
    this.isLoading = false,
    this.error,
    this.templates = const [],
    this.name = '',
    this.triggerType = 'telegram',
    this.templateId,
    this.prompt = '',
    this.metadata = const {},
    this.googleSheetsConnected = false,
    this.gmailConnected = false,
    this.googleCalendarConnected = false,
    this.telegramToken = '',
    this.twilioAccountSid = '',
    this.twilioAuthToken = '',
    this.whatsappNumber = '',
    this.discordBotToken = '',
    this.discordApplicationId = '',
    this.discordPublicKey = '',
    this.selectedFiles = const [],
  });

  CreateWorkflowState copyWith({
    int? currentStep,
    bool? isLoading,
    String? error,
    List<TemplateModel>? templates,
    String? name,
    String? triggerType,
    String? templateId,
    String? prompt,
    Map<String, dynamic>? metadata,
    bool? googleSheetsConnected,
    bool? gmailConnected,
    bool? googleCalendarConnected,
    String? telegramToken,
    String? twilioAccountSid,
    String? twilioAuthToken,
    String? whatsappNumber,
    String? discordBotToken,
    String? discordApplicationId,
    String? discordPublicKey,
    List<File>? selectedFiles,
  }) {
    return CreateWorkflowState(
      currentStep: currentStep ?? this.currentStep,
      isLoading: isLoading ?? this.isLoading,
      error: error,
      templates: templates ?? this.templates,
      name: name ?? this.name,
      triggerType: triggerType ?? this.triggerType,
      templateId: templateId ?? this.templateId,
      prompt: prompt ?? this.prompt,
      metadata: metadata ?? this.metadata,
      googleSheetsConnected: googleSheetsConnected ?? this.googleSheetsConnected,
      gmailConnected: gmailConnected ?? this.gmailConnected,
      googleCalendarConnected: googleCalendarConnected ?? this.googleCalendarConnected,
      telegramToken: telegramToken ?? this.telegramToken,
      twilioAccountSid: twilioAccountSid ?? this.twilioAccountSid,
      twilioAuthToken: twilioAuthToken ?? this.twilioAuthToken,
      whatsappNumber: whatsappNumber ?? this.whatsappNumber,
      discordBotToken: discordBotToken ?? this.discordBotToken,
      discordApplicationId: discordApplicationId ?? this.discordApplicationId,
      discordPublicKey: discordPublicKey ?? this.discordPublicKey,
      selectedFiles: selectedFiles ?? this.selectedFiles,
    );
  }
}

class CreateWorkflowNotifier extends StateNotifier<CreateWorkflowState> {
  final WorkflowRepository _repository;
  final Ref _ref;

  CreateWorkflowNotifier(this._repository, this._ref) : super(CreateWorkflowState());

  /// Load templates for the currently selected platform
  Future<void> loadTemplates() async {
    state = state.copyWith(isLoading: true);
    try {
      final templates = await _repository.getTemplates(platform: state.triggerType);
      state = state.copyWith(
        isLoading: false,
        templates: templates,
      );

      // Auto-select first template if none selected
      if (templates.isNotEmpty && state.templateId == null) {
        selectTemplate(templates.first.id);
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  /// Switch platform and reload templates
  Future<void> changePlatform(String platform) async {
    if (platform == state.triggerType) return;

    state = state.copyWith(
      triggerType: platform,
      templateId: null,
      templates: [],
      metadata: {},
    );
    await loadTemplates();
  }

  void nextStep() {
    if (state.currentStep < 2) {
      state = state.copyWith(currentStep: state.currentStep + 1);
    }
  }

  void previousStep() {
    if (state.currentStep > 0) {
      state = state.copyWith(currentStep: state.currentStep - 1);
    }
  }

  void updateName(String name) {
    state = state.copyWith(name: name);
  }

  void selectTemplate(String id) {
    final template = state.templates.firstWhere((t) => t.id == id, orElse: () => state.templates.first);

    final defaultMeta = <String, dynamic>{};
    for (var field in template.configFields) {
      if (field.defaultValue != null) {
        defaultMeta[field.key] = field.defaultValue;
      }
    }

    state = state.copyWith(
      templateId: id,
      metadata: {...defaultMeta, ...state.metadata},
    );
  }

  void updateMetadata(String key, dynamic value) {
    state = state.copyWith(
      metadata: {...state.metadata, key: value},
    );
  }

  void updatePrompt(String prompt) {
    state = state.copyWith(prompt: prompt);
  }

  // Telegram
  void updateToken(String token) {
    state = state.copyWith(telegramToken: token);
  }

  // WhatsApp (Twilio)
  void updateTwilioAccountSid(String sid) {
    state = state.copyWith(twilioAccountSid: sid);
  }

  void updateTwilioAuthToken(String token) {
    state = state.copyWith(twilioAuthToken: token);
  }

  void updateWhatsappNumber(String number) {
    state = state.copyWith(whatsappNumber: number);
  }

  // Discord
  void updateDiscordBotToken(String token) {
    state = state.copyWith(discordBotToken: token);
  }

  void updateDiscordApplicationId(String id) {
    state = state.copyWith(discordApplicationId: id);
  }

  void updateDiscordPublicKey(String key) {
    state = state.copyWith(discordPublicKey: key);
  }

  void addFile(File file) {
    state = state.copyWith(selectedFiles: [...state.selectedFiles, file]);
  }

  void removeFile(int index) {
    final list = List<File>.from(state.selectedFiles);
    list.removeAt(index);
    state = state.copyWith(selectedFiles: list);
  }

  void toggleGoogleSheetsConnection() {
    state = state.copyWith(googleSheetsConnected: !state.googleSheetsConnected);
  }

  void toggleGmailConnection() {
    state = state.copyWith(gmailConnected: !state.gmailConnected);
  }

  void toggleGoogleCalendarConnection() {
    state = state.copyWith(googleCalendarConnected: !state.googleCalendarConnected);
  }

  /// Validate Step 3 fields based on platform
  bool _hasValidCredentials() {
    switch (state.triggerType) {
      case 'whatsapp':
        return state.twilioAccountSid.trim().isNotEmpty &&
            state.twilioAuthToken.trim().isNotEmpty &&
            state.whatsappNumber.trim().isNotEmpty;
      case 'discord':
        return state.discordBotToken.trim().isNotEmpty &&
            state.discordApplicationId.trim().isNotEmpty &&
            state.discordPublicKey.trim().isNotEmpty;
      default: // telegram
        return state.telegramToken.trim().isNotEmpty;
    }
  }

  /// Create workflow with platform-specific metadata
  Future<WorkflowModel?> createWorkflow() async {
    if (state.name.isEmpty || state.templateId == null || !_hasValidCredentials()) {
      state = state.copyWith(error: "Please fill all required fields");
      return null;
    }

    state = state.copyWith(isLoading: true);
    try {
      final platformMeta = <String, dynamic>{
        ...state.metadata,
        'prompt': state.prompt,
      };

      // Add platform-specific credentials
      switch (state.triggerType) {
        case 'whatsapp':
          platformMeta['twilioAccountSid'] = state.twilioAccountSid;
          platformMeta['twilioAuthToken'] = state.twilioAuthToken;
          platformMeta['whatsappNumber'] = state.whatsappNumber;
          break;
        case 'discord':
          platformMeta['discordBotToken'] = state.discordBotToken;
          platformMeta['discordApplicationId'] = state.discordApplicationId;
          platformMeta['discordPublicKey'] = state.discordPublicKey;
          break;
        default: // telegram
          platformMeta['telegramBotToken'] = state.telegramToken;
          break;
      }

      final data = {
        'name': state.name,
        'triggerType': state.triggerType,
        'templateId': state.templateId,
        'prompt': state.prompt,
        'metadata': platformMeta,
      };

      final workflow = await _repository.createWorkflow(data);

      // Handle RAG uploads if files are selected
      if (state.selectedFiles.isNotEmpty) {
        try {
          var kb = await _repository.getKnowledgeBase(workflow.id);
          
          // Create KB if it doesn't exist
          kb ??= await _repository.createKnowledgeBase(
            workflowId: workflow.id,
            name: '${state.name} Knowledge Base',
          );

          for (final file in state.selectedFiles) {
            await _repository.uploadFile(kb.id, file);
          }
        } catch (kbError) {
          // Log KB error but don't fail the whole creation if workflow exists
          print('KB Upload Error: $kbError');
        }
      }

      // Refresh list
      _ref.invalidate(workflowListProvider); // Ensure fresh reload

      state = state.copyWith(isLoading: false, selectedFiles: []);
      return workflow;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return null;
    }
  }
}

final createWorkflowProvider = StateNotifierProvider.autoDispose<CreateWorkflowNotifier, CreateWorkflowState>((ref) {
  final repository = ref.watch(workflowRepositoryProvider);
  return CreateWorkflowNotifier(repository, ref);
});
