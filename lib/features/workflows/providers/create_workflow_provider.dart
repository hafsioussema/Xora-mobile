import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/template_model.dart';
import '../models/workflow_model.dart';
import '../repositories/workflow_repository.dart';
import 'workflow_providers.dart';

// State class for the creation wizard
class CreateWorkflowState {
  final int currentStep;
  final bool isLoading;
  final String? error;
  final List<TemplateModel> templates;
  
  // Form Data
  final String name;
  final String triggerType;
  final String? templateId;
  final String telegramToken;
  final String prompt;
  final Map<String, dynamic> metadata;
  final bool googleSheetsConnected;
  final bool gmailConnected;
  final bool googleCalendarConnected;

  CreateWorkflowState({
    this.currentStep = 0,
    this.isLoading = false,
    this.error,
    this.templates = const [],
    this.name = '',
    this.triggerType = 'telegram',
    this.templateId,
    this.telegramToken = '',
    this.prompt = '',
    this.metadata = const {},
    this.googleSheetsConnected = false,
    this.gmailConnected = false,
    this.googleCalendarConnected = false,
  });

  CreateWorkflowState copyWith({
    int? currentStep,
    bool? isLoading,
    String? error,
    List<TemplateModel>? templates,
    String? name,
    String? triggerType,
    String? templateId,
    String? telegramToken,
    String? prompt,
    Map<String, dynamic>? metadata,
    bool? googleSheetsConnected,
    bool? gmailConnected,
    bool? googleCalendarConnected,
  }) {
    return CreateWorkflowState(
      currentStep: currentStep ?? this.currentStep,
      isLoading: isLoading ?? this.isLoading,
      error: error, // Reset error on change unless explicitly passed
      templates: templates ?? this.templates,
      name: name ?? this.name,
      triggerType: triggerType ?? this.triggerType,
      templateId: templateId ?? this.templateId,
      telegramToken: telegramToken ?? this.telegramToken,
      prompt: prompt ?? this.prompt,
      metadata: metadata ?? this.metadata,
      googleSheetsConnected: googleSheetsConnected ?? this.googleSheetsConnected,
      gmailConnected: gmailConnected ?? this.gmailConnected,
      googleCalendarConnected: googleCalendarConnected ?? this.googleCalendarConnected,
    );
  }
}

class CreateWorkflowNotifier extends StateNotifier<CreateWorkflowState> {
  final WorkflowRepository _repository;
  final Ref _ref;

  CreateWorkflowNotifier(this._repository, this._ref) : super(CreateWorkflowState());

  Future<void> loadTemplates() async {
    state = state.copyWith(isLoading: true);
    try {
      final templates = await _repository.getTemplates();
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
    // Find template to load default config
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

  void updateToken(String token) {
    state = state.copyWith(telegramToken: token);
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

  Future<WorkflowModel?> createWorkflow() async {
    if (state.name.isEmpty || state.templateId == null || state.telegramToken.isEmpty) {
      state = state.copyWith(error: "Please fill all required fields");
      return null;
    }

    state = state.copyWith(isLoading: true);
    try {
      final data = {
        'name': state.name,
        'triggerType': state.triggerType,
        'templateId': state.templateId,
        'prompt': state.prompt,
        'metadata': {
          ...state.metadata,
          'telegramBotToken': state.telegramToken,
          'prompt': state.prompt,
        }
      };

      final workflow = await _repository.createWorkflow(data);
      
      // Refresh list
      _ref.refresh(workflowListProvider);
      
      state = state.copyWith(isLoading: false);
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
