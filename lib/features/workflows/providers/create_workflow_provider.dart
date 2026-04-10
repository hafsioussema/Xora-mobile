import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/template_model.dart';
import '../models/workflow_model.dart';
import '../repositories/workflow_repository.dart';
import 'workflow_providers.dart';

class CreateWorkflowState {
  final int currentStep;
  final bool isLoading;
  final String? error;
  final List<TemplateModel> templates;

  final String name;
  final String triggerType;
  final String? templateId;
  final String prompt;
  final String description;
  final Map<String, dynamic> metadata;

  final bool googleSheetsConnected;
  final bool gmailConnected;
  final bool googleCalendarConnected;

  final bool isConnectingGoogle;
  final bool isCheckingGoogleStatus;

  final String telegramToken;
  final String twilioAccountSid;
  final String twilioAuthToken;
  final String whatsappNumber;
  final String discordBotToken;
  final String discordApplicationId;
  final String discordPublicKey;
  final List<File> selectedFiles;

  final WorkflowModel? createdWorkflow;

  CreateWorkflowState({
    this.currentStep = 0,
    this.isLoading = false,
    this.error,
    this.templates = const [],
    this.name = '',
    this.triggerType = 'telegram',
    this.templateId,
    this.prompt = '',
    this.description = '',
    this.metadata = const {},
    this.googleSheetsConnected = false,
    this.gmailConnected = false,
    this.googleCalendarConnected = false,
    this.isConnectingGoogle = false,
    this.isCheckingGoogleStatus = false,
    this.telegramToken = '',
    this.twilioAccountSid = '',
    this.twilioAuthToken = '',
    this.whatsappNumber = '',
    this.discordBotToken = '',
    this.discordApplicationId = '',
    this.discordPublicKey = '',
    this.selectedFiles = const [],
    this.createdWorkflow,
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
    String? description,
    Map<String, dynamic>? metadata,
    bool? googleSheetsConnected,
    bool? gmailConnected,
    bool? googleCalendarConnected,
    bool? isConnectingGoogle,
    bool? isCheckingGoogleStatus,
    String? telegramToken,
    String? twilioAccountSid,
    String? twilioAuthToken,
    String? whatsappNumber,
    String? discordBotToken,
    String? discordApplicationId,
    String? discordPublicKey,
    List<File>? selectedFiles,
    WorkflowModel? createdWorkflow,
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
      description: description ?? this.description,
      metadata: metadata ?? this.metadata,
      googleSheetsConnected:
          googleSheetsConnected ?? this.googleSheetsConnected,
      gmailConnected: gmailConnected ?? this.gmailConnected,
      googleCalendarConnected:
          googleCalendarConnected ?? this.googleCalendarConnected,
      isConnectingGoogle: isConnectingGoogle ?? this.isConnectingGoogle,
      isCheckingGoogleStatus:
          isCheckingGoogleStatus ?? this.isCheckingGoogleStatus,
      telegramToken: telegramToken ?? this.telegramToken,
      twilioAccountSid: twilioAccountSid ?? this.twilioAccountSid,
      twilioAuthToken: twilioAuthToken ?? this.twilioAuthToken,
      whatsappNumber: whatsappNumber ?? this.whatsappNumber,
      discordBotToken: discordBotToken ?? this.discordBotToken,
      discordApplicationId: discordApplicationId ?? this.discordApplicationId,
      discordPublicKey: discordPublicKey ?? this.discordPublicKey,
      selectedFiles: selectedFiles ?? this.selectedFiles,
      createdWorkflow: createdWorkflow ?? this.createdWorkflow,
    );
  }

  bool get isManualMode => triggerType == 'manual';

  bool get canSubmit {
    if (name.trim().isEmpty) return false;
    if (templateId == null || templateId!.trim().isEmpty) return false;

    if (isManualMode) {
      return true;
    }

    switch (triggerType) {
      case 'whatsapp':
        return twilioAccountSid.trim().isNotEmpty &&
            twilioAuthToken.trim().isNotEmpty &&
            whatsappNumber.trim().isNotEmpty;
      case 'discord':
        return discordBotToken.trim().isNotEmpty &&
            discordApplicationId.trim().isNotEmpty &&
            discordPublicKey.trim().isNotEmpty;
      default:
        return telegramToken.trim().isNotEmpty;
    }
  }
}

class CreateWorkflowNotifier extends StateNotifier<CreateWorkflowState> {
  final WorkflowRepository _repository;
  final Ref _ref;

  CreateWorkflowNotifier(this._repository, this._ref)
      : super(CreateWorkflowState());

  Future<void> loadTemplates() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final templates = state.triggerType == 'manual'
          ? _repository.getManualTemplates()
          : await _repository.getTemplates(platform: state.triggerType);

      final selectedTemplate = state.templateId != null &&
              templates.any((template) => template.id == state.templateId)
          ? state.templateId
          : (templates.isNotEmpty ? templates.first.id : null);

      final nextMetadata = selectedTemplate == null
          ? state.metadata
          : _mergeDefaultTemplateMetadata(
              templates, selectedTemplate, state.metadata);

      state = state.copyWith(
        isLoading: false,
        templates: templates,
        templateId: selectedTemplate,
        metadata: nextMetadata,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Map<String, dynamic> _mergeDefaultTemplateMetadata(
    List<TemplateModel> templates,
    String templateId,
    Map<String, dynamic> current,
  ) {
    final template = templates.firstWhere(
      (template) => template.id == templateId,
      orElse: () => templates.first,
    );

    final defaults = <String, dynamic>{};
    for (final field in template.configFields) {
      if (field.defaultValue != null) {
        defaults[field.key] = field.defaultValue;
      }
    }
    return {
      ...defaults,
      ...current,
    };
  }

  Future<void> changePlatform(String platform) async {
    if (platform == state.triggerType) return;

    state = state.copyWith(
      triggerType: platform,
      templateId: null,
      templates: [],
      metadata: {},
      error: null,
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
    state = state.copyWith(name: name, error: null);
  }

  void updateDescription(String description) {
    state = state.copyWith(description: description, error: null);
  }

  void selectTemplate(String id) {
    if (state.templates.isEmpty) return;
    final nextMeta =
        _mergeDefaultTemplateMetadata(state.templates, id, state.metadata);
    state = state.copyWith(templateId: id, metadata: nextMeta, error: null);
  }

  void updateMetadata(String key, dynamic value) {
    state = state.copyWith(
      metadata: {
        ...state.metadata,
        key: value,
      },
      error: null,
    );
  }

  void updatePrompt(String prompt) {
    state = state.copyWith(prompt: prompt, error: null);
  }

  void updateToken(String token) {
    state = state.copyWith(telegramToken: token, error: null);
  }

  void updateTwilioAccountSid(String sid) {
    state = state.copyWith(twilioAccountSid: sid, error: null);
  }

  void updateTwilioAuthToken(String token) {
    state = state.copyWith(twilioAuthToken: token, error: null);
  }

  void updateWhatsappNumber(String number) {
    state = state.copyWith(whatsappNumber: number, error: null);
  }

  void updateDiscordBotToken(String token) {
    state = state.copyWith(discordBotToken: token, error: null);
  }

  void updateDiscordApplicationId(String id) {
    state = state.copyWith(discordApplicationId: id, error: null);
  }

  void updateDiscordPublicKey(String key) {
    state = state.copyWith(discordPublicKey: key, error: null);
  }

  void addFile(File file) {
    state = state
        .copyWith(selectedFiles: [...state.selectedFiles, file], error: null);
  }

  void removeFile(int index) {
    final list = List<File>.from(state.selectedFiles);
    if (index < 0 || index >= list.length) return;
    list.removeAt(index);
    state = state.copyWith(selectedFiles: list, error: null);
  }

  Future<void> startGoogleOAuth() async {
    state = state.copyWith(isConnectingGoogle: true, error: null);
    try {
      final authUrl = await _repository.getGoogleAuthorizeUrl();
      if (authUrl.trim().isEmpty) {
        throw Exception('Google authorization URL is empty');
      }

      final uri = Uri.parse(authUrl);
      final canLaunch = await canLaunchUrl(uri);
      if (!canLaunch) {
        throw Exception('Cannot open Google authorization URL on this device');
      }

      final launched =
          await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched) {
        throw Exception('Failed to launch Google authorization in browser');
      }
    } catch (e) {
      state = state.copyWith(error: e.toString());
    } finally {
      state = state.copyWith(isConnectingGoogle: false);
    }
  }

  Future<void> refreshGoogleConnectionStatus() async {
    state = state.copyWith(isCheckingGoogleStatus: true, error: null);
    try {
      final connected = await _repository.getGoogleConnectionStatus();
      state = state.copyWith(
        googleSheetsConnected: connected,
        gmailConnected: connected,
        googleCalendarConnected: connected,
      );
    } catch (e) {
      state = state.copyWith(error: e.toString());
    } finally {
      state = state.copyWith(isCheckingGoogleStatus: false);
    }
  }

  Future<void> disconnectGoogle() async {
    state = state.copyWith(isCheckingGoogleStatus: true, error: null);
    try {
      await _repository.disconnectGoogle();
      state = state.copyWith(
        googleSheetsConnected: false,
        gmailConnected: false,
        googleCalendarConnected: false,
      );
    } catch (e) {
      state = state.copyWith(error: e.toString());
    } finally {
      state = state.copyWith(isCheckingGoogleStatus: false);
    }
  }

  Future<WorkflowModel?> createWorkflow() async {
    if (!state.canSubmit) {
      state = state.copyWith(
        error: 'Please fill all required fields before launching.',
      );
      return null;
    }

    state = state.copyWith(isLoading: true, error: null);
    try {
      final platformMeta = <String, dynamic>{
        ...state.metadata,
      };

      if (state.prompt.trim().isNotEmpty) {
        platformMeta['prompt'] = state.prompt.trim();
      }

      switch (state.triggerType) {
        case 'whatsapp':
          platformMeta['twilioAccountSid'] = state.twilioAccountSid.trim();
          platformMeta['twilioAuthToken'] = state.twilioAuthToken.trim();
          platformMeta['whatsappNumber'] = state.whatsappNumber.trim();
          platformMeta['TWILIO_ACCOUNT_SID'] = state.twilioAccountSid.trim();
          platformMeta['TWILIO_AUTH_TOKEN'] = state.twilioAuthToken.trim();
          platformMeta['WHATSAPP_NUMBER'] = state.whatsappNumber.trim();
          break;
        case 'discord':
          platformMeta['discordBotToken'] = state.discordBotToken.trim();
          platformMeta['discordApplicationId'] =
              state.discordApplicationId.trim();
          platformMeta['discordPublicKey'] = state.discordPublicKey.trim();
          platformMeta['BOT_TOKEN'] = state.discordBotToken.trim();
          platformMeta['APPLICATION_ID'] = state.discordApplicationId.trim();
          platformMeta['PUBLIC_KEY'] = state.discordPublicKey.trim();
          break;
        case 'telegram':
          platformMeta['telegramBotToken'] = state.telegramToken.trim();
          platformMeta['BOT_TOKEN'] = state.telegramToken.trim();
          break;
        case 'manual':
          break;
        default:
          break;
      }

      final payload = {
        'name': state.name.trim(),
        'description':
            state.description.trim().isEmpty ? null : state.description.trim(),
        'triggerType': state.triggerType,
        'templateId': state.templateId,
        'metadata': platformMeta,
      };

      final workflow = await _repository.createWorkflow(payload);

      if (state.selectedFiles.isNotEmpty) {
        try {
          var kb = await _repository.getKnowledgeBase(workflow.id);
          kb ??= await _repository.createKnowledgeBase(
            workflowId: workflow.id,
            name: '${state.name.trim()} Knowledge Base',
          );

          for (final file in state.selectedFiles) {
            await _repository.uploadFile(kb.id, file);
          }
        } catch (kbError) {
          state = state.copyWith(
            error:
                'Workflow created, but one or more knowledge files failed to upload: $kbError',
          );
        }
      }

      _ref.invalidate(workflowListProvider);

      state = state.copyWith(
        isLoading: false,
        selectedFiles: const [],
        createdWorkflow: workflow,
      );
      return workflow;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return null;
    }
  }

  void clearError() {
    state = state.copyWith(error: null);
  }
}

final createWorkflowProvider = StateNotifierProvider.autoDispose<
    CreateWorkflowNotifier, CreateWorkflowState>((ref) {
  final repository = ref.watch(workflowRepositoryProvider);
  return CreateWorkflowNotifier(repository, ref);
});
