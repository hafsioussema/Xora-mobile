import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/animated_background.dart';
import '../../../widgets/command_list_widget.dart';
import '../../../widgets/glass_button.dart';
import '../../../widgets/glass_card.dart';
import '../models/template_model.dart';
import '../providers/create_workflow_provider.dart';
import 'workflow_creation_result_screen.dart';

class CreateWorkflowScreen extends ConsumerStatefulWidget {
  final String initialTriggerType;

  const CreateWorkflowScreen({
    super.key,
    this.initialTriggerType = 'telegram',
  });

  @override
  ConsumerState<CreateWorkflowScreen> createState() =>
      _CreateWorkflowScreenState();
}

class _CreateWorkflowScreenState extends ConsumerState<CreateWorkflowScreen>
    with WidgetsBindingObserver {
  final PageController _pageController = PageController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    Future.microtask(() async {
      final notifier = ref.read(createWorkflowProvider.notifier);
      if (widget.initialTriggerType != 'telegram') {
        await notifier.changePlatform(widget.initialTriggerType);
      } else {
        await notifier.loadTemplates();
      }
      await notifier.refreshGoogleConnectionStatus();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pageController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(createWorkflowProvider.notifier).refreshGoogleConnectionStatus();
    }
    super.didChangeAppLifecycleState(state);
  }

  Future<void> _nextPage(CreateWorkflowState state) async {
    if (!_validateCurrentStep(state)) {
      return;
    }

    final notifier = ref.read(createWorkflowProvider.notifier);
    if (state.currentStep < 2) {
      notifier.nextStep();
      await _pageController.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _previousPage(CreateWorkflowState state) async {
    final notifier = ref.read(createWorkflowProvider.notifier);
    if (state.currentStep == 0) {
      Navigator.pop(context);
      return;
    }

    notifier.previousStep();
    await _pageController.previousPage(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
    );
  }

  bool _validateCurrentStep(CreateWorkflowState state) {
    switch (state.currentStep) {
      case 0:
        if (state.name.trim().isEmpty) {
          _showHint('Please enter a workflow name.');
          return false;
        }
        if (state.templateId == null) {
          _showHint('Please select a template.');
          return false;
        }
        return true;
      case 1:
        return true;
      case 2:
        if (!state.canSubmit) {
          _showHint('Please complete required credentials before launching.');
          return false;
        }
        return true;
      default:
        return true;
    }
  }

  void _showHint(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _launch(CreateWorkflowState state) async {
    if (!_validateCurrentStep(state)) {
      return;
    }

    final workflow =
        await ref.read(createWorkflowProvider.notifier).createWorkflow();
    final nextState = ref.read(createWorkflowProvider);

    if (!mounted) return;

    if (workflow != null) {
      await Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => WorkflowCreationResultScreen(
            workflow: workflow,
            sourceLabel: state.triggerType == 'manual' ? 'Manual' : 'Template',
          ),
        ),
      );
      return;
    }

    if (nextState.error != null) {
      _showHint(nextState.error!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(createWorkflowProvider);

    return Scaffold(
      backgroundColor: AppTheme.bgPrimary,
      body: Stack(
        children: [
          const Positioned.fill(child: AnimatedBackground()),
          SafeArea(
            child: Column(
              children: [
                _Header(
                  currentStep: state.currentStep,
                  onBack: () => _previousPage(state),
                ),
                if (state.error != null)
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: GlassCard(
                      padding: const EdgeInsets.all(12),
                      borderColor: AppTheme.errorColor.withOpacity(0.35),
                      backgroundColor: AppTheme.errorColor.withOpacity(0.08),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline,
                              color: AppTheme.errorColor, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              state.error!,
                              style: const TextStyle(
                                color: AppTheme.errorColor,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => ref
                                .read(createWorkflowProvider.notifier)
                                .clearError(),
                            icon: const Icon(Icons.close,
                                color: AppTheme.errorColor, size: 16),
                            constraints: const BoxConstraints(),
                            padding: EdgeInsets.zero,
                          ),
                        ],
                      ),
                    ),
                  ),
                Expanded(
                  child: PageView(
                    controller: _pageController,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      _Step1Setup(state: state),
                      _Step2Config(state: state),
                      _Step3Launch(state: state),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  decoration: const BoxDecoration(
                    border:
                        Border(top: BorderSide(color: AppTheme.glassBorder)),
                    color: AppTheme.glassBg,
                  ),
                  child: Row(
                    children: [
                      if (state.currentStep > 0)
                        Expanded(
                          child: GlassButton(
                            text: 'Back',
                            isOutlined: true,
                            onPressed: state.isLoading
                                ? () {}
                                : () => _previousPage(state),
                          ),
                        ),
                      if (state.currentStep > 0) const SizedBox(width: 10),
                      Expanded(
                        child: GlassButton(
                          text: state.currentStep == 2
                              ? 'Launch Workflow'
                              : 'Continue',
                          gradient: state.currentStep == 2
                              ? const LinearGradient(
                                  colors: [
                                    AppTheme.neonGreen,
                                    AppTheme.neonCyan
                                  ],
                                )
                              : null,
                          onPressed: state.isLoading
                              ? () {}
                              : () {
                                  if (state.currentStep == 2) {
                                    _launch(state);
                                  } else {
                                    _nextPage(state);
                                  }
                                },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (state.isLoading)
            Container(
              color: Colors.black.withOpacity(0.4),
              child: const Center(
                child: CircularProgressIndicator(color: AppTheme.neonCyan),
              ),
            ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final int currentStep;
  final VoidCallback onBack;

  const _Header({required this.currentStep, required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: onBack,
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
                  'Create Workflow',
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
          Row(
            children: [
              _step(1, 'Setup', currentStep == 0, currentStep > 0),
              _line(currentStep > 0),
              _step(2, 'Config', currentStep == 1, currentStep > 1),
              _line(currentStep > 1),
              _step(3, 'Launch', currentStep == 2, false),
            ],
          ),
        ],
      ),
    );
  }

  Widget _line(bool complete) {
    return Expanded(
      child: Container(
        height: 2,
        color: complete ? AppTheme.neonCyan : AppTheme.glassBorder,
      ),
    );
  }

  Widget _step(int number, String label, bool active, bool complete) {
    final color =
        complete || active ? AppTheme.neonCyan : AppTheme.textTertiary;

    return Column(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: complete || active ? AppTheme.neonCyan : Colors.transparent,
            border: Border.all(color: color),
          ),
          alignment: Alignment.center,
          child: complete
              ? const Icon(Icons.check, size: 14, color: Colors.black)
              : Text(
                  '$number',
                  style: TextStyle(
                    color: active ? Colors.black : AppTheme.textSecondary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
              color: color, fontSize: 10, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _Step1Setup extends ConsumerWidget {
  final CreateWorkflowState state;

  const _Step1Setup({required this.state});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(createWorkflowProvider.notifier);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Workflow Identity',
            style: GoogleFonts.inter(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Choose platform, template, and basic naming.',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 16),
          TextFormField(
            key: const ValueKey('workflow-name'),
            initialValue: state.name,
            onChanged: notifier.updateName,
            style: const TextStyle(color: AppTheme.textPrimary),
            decoration: InputDecoration(
              labelText: 'Workflow Name',
              labelStyle: const TextStyle(color: AppTheme.textSecondary),
              hintText: 'e.g. Customer Support Assistant',
              hintStyle: const TextStyle(color: AppTheme.textTertiary),
              filled: true,
              fillColor: AppTheme.glassBg,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppTheme.glassBorder),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            key: const ValueKey('workflow-description'),
            initialValue: state.description,
            onChanged: notifier.updateDescription,
            maxLines: 2,
            style: const TextStyle(color: AppTheme.textPrimary),
            decoration: InputDecoration(
              labelText: 'Description (optional)',
              labelStyle: const TextStyle(color: AppTheme.textSecondary),
              hintText: 'What this workflow should do',
              hintStyle: const TextStyle(color: AppTheme.textTertiary),
              filled: true,
              fillColor: AppTheme.glassBg,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppTheme.glassBorder),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Platform',
            style: GoogleFonts.inter(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _platformChip(
                label: 'Telegram',
                selected: state.triggerType == 'telegram',
                color: const Color(0xFF2DB7F5),
                onTap: () => notifier.changePlatform('telegram'),
              ),
              _platformChip(
                label: 'WhatsApp',
                selected: state.triggerType == 'whatsapp',
                color: AppTheme.neonGreen,
                onTap: () => notifier.changePlatform('whatsapp'),
              ),
              _platformChip(
                label: 'Discord',
                selected: state.triggerType == 'discord',
                color: const Color(0xFF8998FF),
                onTap: () => notifier.changePlatform('discord'),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            'Template',
            style: GoogleFonts.inter(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 10),
          if (state.templates.isEmpty)
            GlassCard(
              padding: const EdgeInsets.all(14),
              child: const Text(
                'No templates found for this platform.',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
              ),
            )
          else
            ...state.templates.map((template) {
              final selected = state.templateId == template.id;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: GestureDetector(
                  onTap: () => notifier.selectTemplate(template.id),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: selected
                          ? AppTheme.neonCyan.withOpacity(0.1)
                          : AppTheme.glassBg,
                      border: Border.all(
                        color:
                            selected ? AppTheme.neonCyan : AppTheme.glassBorder,
                      ),
                    ),
                    child: Row(
                      children: [
                        Text(template.icon,
                            style: const TextStyle(fontSize: 22)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                template.name,
                                style: const TextStyle(
                                  color: AppTheme.textPrimary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                template.description,
                                style: const TextStyle(
                                  color: AppTheme.textSecondary,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (selected)
                          const Icon(Icons.check_circle,
                              color: AppTheme.neonCyan, size: 18),
                      ],
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _platformChip({
    required String label,
    required bool selected,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: selected ? color.withOpacity(0.17) : AppTheme.glassBg,
          border: Border.all(color: selected ? color : AppTheme.glassBorder),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? color : AppTheme.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _Step2Config extends ConsumerWidget {
  final CreateWorkflowState state;

  const _Step2Config({required this.state});

  bool _shouldHideField(String? templateId, String key) {
    if (templateId == null) return false;

    final hiddenFields = <String, List<String>>{
      'telegram-faq': ['SHEET_NAME', 'sheetName'],
      'telegram-lead-collector': [
        'SHEET_NAME',
        'sheetName',
        'NOTIFICATION_EMAIL',
        'ADMIN_EMAIL'
      ],
      'telegram-appointment': ['NOTIFICATION_EMAIL'],
      'whatsapp-faq': ['SHEET_NAME', 'sheetName'],
      'whatsapp-lead-collector': [
        'SHEET_NAME',
        'sheetName',
        'NOTIFICATION_EMAIL',
        'ADMIN_EMAIL'
      ],
      'whatsapp-appointment': ['NOTIFICATION_EMAIL'],
      'discord-faq': ['SHEET_NAME', 'sheetName'],
      'discord-lead-collector': [
        'SHEET_NAME',
        'sheetName',
        'NOTIFICATION_EMAIL',
        'ADMIN_EMAIL'
      ],
      'discord-appointment': ['NOTIFICATION_EMAIL'],
    };

    return hiddenFields[templateId]?.contains(key) ?? false;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(createWorkflowProvider.notifier);
    final selectedTemplate = state.templates.isEmpty
        ? null
        : state.templates.firstWhere(
            (template) => template.id == state.templateId,
            orElse: () => state.templates.first,
          );

    if (selectedTemplate == null) {
      return const Center(
        child: Text(
          'No template selected.',
          style: TextStyle(color: AppTheme.textSecondary),
        ),
      );
    }

    final needsGoogle = selectedTemplate.configFields
        .any((field) => field.requiresOAuth || field.type == 'googleSheet');

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Template Configuration',
            style: GoogleFonts.inter(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            selectedTemplate.name,
            style: const TextStyle(color: AppTheme.neonCyan, fontSize: 12),
          ),
          const SizedBox(height: 12),
          if (needsGoogle)
            _GoogleConnectionCard(
              state: state,
              onConnect: notifier.startGoogleOAuth,
              onCheck: notifier.refreshGoogleConnectionStatus,
              onDisconnect: notifier.disconnectGoogle,
            ),
          if (needsGoogle) const SizedBox(height: 12),
          if (selectedTemplate.supportsKnowledgeBase)
            _KnowledgeSourceCard(state: state)
          else if (selectedTemplate.configFields.isEmpty)
            TextFormField(
              key: const ValueKey('default-system-prompt'),
              initialValue: state.prompt,
              maxLines: 5,
              onChanged: notifier.updatePrompt,
              style: const TextStyle(color: AppTheme.textPrimary),
              decoration: InputDecoration(
                labelText: 'System Prompt',
                labelStyle: const TextStyle(color: AppTheme.textSecondary),
                hintText: 'You are a helpful assistant...',
                hintStyle: const TextStyle(color: AppTheme.textTertiary),
                filled: true,
                fillColor: AppTheme.glassBg,
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppTheme.glassBorder),
                ),
              ),
            )
          else
            ...selectedTemplate.configFields.map((field) {
              if (_shouldHideField(state.templateId, field.key)) {
                return const SizedBox.shrink();
              }

              if (field.requiresOAuth || field.type == 'googleSheet') {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _OAuthStatusField(field: field, state: state),
                );
              }

              if (field.type == 'commandList') {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: CommandListWidget(
                    initialItems: (state.metadata[field.key] as List?) ??
                        (field.defaultValue as List?) ??
                        [],
                    onChanged: (items) =>
                        notifier.updateMetadata(field.key, items),
                  ),
                );
              }

              if (field.type == 'select' && field.options != null) {
                final options = field.options!;
                final currentValue =
                    (state.metadata[field.key] ?? field.defaultValue)
                        ?.toString();
                final selectedValue = options.contains(currentValue)
                    ? currentValue
                    : options.first;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        field.label,
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: AppTheme.glassBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.glassBorder),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: selectedValue,
                            dropdownColor: AppTheme.cardSurface,
                            style: const TextStyle(color: AppTheme.textPrimary),
                            isExpanded: true,
                            icon: const Icon(Icons.arrow_drop_down,
                                color: AppTheme.textSecondary),
                            items: options
                                .map((value) => DropdownMenuItem(
                                    value: value, child: Text(value)))
                                .toList(),
                            onChanged: (value) {
                              if (value != null) {
                                notifier.updateMetadata(field.key, value);
                              }
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }

              final keyboard = field.type == 'number'
                  ? const TextInputType.numberWithOptions(decimal: true)
                  : TextInputType.text;

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      field.label,
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      key: ValueKey('${state.templateId}-${field.key}'),
                      initialValue: (state.metadata[field.key] ??
                              field.defaultValue ??
                              '')
                          .toString(),
                      keyboardType: keyboard,
                      maxLines: field.type == 'textarea' ? 4 : 1,
                      onChanged: (value) =>
                          notifier.updateMetadata(field.key, value),
                      style: const TextStyle(color: AppTheme.textPrimary),
                      decoration: InputDecoration(
                        hintText: field.placeholder,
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
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _Step3Launch extends ConsumerWidget {
  final CreateWorkflowState state;

  const _Step3Launch({required this.state});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(createWorkflowProvider.notifier);
    final selectedTemplate = state.templates.isEmpty
        ? null
        : state.templates.firstWhere(
            (template) => template.id == state.templateId,
            orElse: () => state.templates.first,
          );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GlassCard(
            padding: const EdgeInsets.all(14),
            borderColor: AppTheme.neonGreen.withOpacity(0.35),
            backgroundColor: AppTheme.neonGreen.withOpacity(0.08),
            child: Row(
              children: [
                const Icon(Icons.rocket_launch,
                    color: AppTheme.neonGreen, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    state.isManualMode
                        ? 'Manual workflow will be created empty and ready for future edits.'
                        : 'Final step: provide credentials and launch your workflow.',
                    style: const TextStyle(
                      color: AppTheme.neonGreen,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (!state.isManualMode) ...[
            if (state.triggerType == 'telegram')
              _credentialField(
                label: 'Telegram Bot Token',
                hint: '123456:ABC-DEF...',
                value: state.telegramToken,
                onChanged: notifier.updateToken,
                icon: Icons.vpn_key,
              ),
            if (state.triggerType == 'whatsapp') ...[
              _credentialField(
                label: 'Twilio Account SID',
                hint: 'ACxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx',
                value: state.twilioAccountSid,
                onChanged: notifier.updateTwilioAccountSid,
                icon: Icons.key,
              ),
              _credentialField(
                label: 'Twilio Auth Token',
                hint: 'xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx',
                value: state.twilioAuthToken,
                onChanged: notifier.updateTwilioAuthToken,
                icon: Icons.lock,
                obscureText: true,
              ),
              _credentialField(
                label: 'WhatsApp Number',
                hint: 'whatsapp:+14155238886',
                value: state.whatsappNumber,
                onChanged: notifier.updateWhatsappNumber,
                icon: Icons.phone,
              ),
            ],
            if (state.triggerType == 'discord') ...[
              _credentialField(
                label: 'Discord Bot Token',
                hint: 'MTEz...',
                value: state.discordBotToken,
                onChanged: notifier.updateDiscordBotToken,
                icon: Icons.vpn_key,
                obscureText: true,
              ),
              _credentialField(
                label: 'Application ID',
                hint: '123456789012345678',
                value: state.discordApplicationId,
                onChanged: notifier.updateDiscordApplicationId,
                icon: Icons.tag,
              ),
              _credentialField(
                label: 'Public Key',
                hint: '64-character hex',
                value: state.discordPublicKey,
                onChanged: notifier.updateDiscordPublicKey,
                icon: Icons.security,
              ),
            ],
            const SizedBox(height: 8),
          ],
          Text(
            'Launch Summary',
            style: GoogleFonts.inter(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 8),
          GlassCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                _row('Name', state.name),
                const Divider(color: AppTheme.glassBorder, height: 16),
                _row('Trigger', state.triggerType.toUpperCase()),
                const Divider(color: AppTheme.glassBorder, height: 16),
                _row('Template',
                    selectedTemplate?.name ?? state.templateId ?? 'N/A'),
                const Divider(color: AppTheme.glassBorder, height: 16),
                _row('Google Connected',
                    state.googleSheetsConnected ? 'Yes' : 'No'),
                const Divider(color: AppTheme.glassBorder, height: 16),
                _row(
                    'Knowledge Files', '${state.selectedFiles.length} file(s)'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (!state.canSubmit)
            const Text(
              'Launch button remains disabled until required credentials are provided.',
              style: TextStyle(color: AppTheme.neonOrange, fontSize: 11),
            ),
        ],
      ),
    );
  }

  Widget _credentialField({
    required String label,
    required String hint,
    required String value,
    required ValueChanged<String> onChanged,
    required IconData icon,
    bool obscureText = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            key: ValueKey('launch-$label'),
            initialValue: value,
            onChanged: onChanged,
            obscureText: obscureText,
            style: const TextStyle(color: AppTheme.textPrimary),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(color: AppTheme.textTertiary),
              prefixIcon: Icon(icon, color: AppTheme.textSecondary),
              filled: true,
              fillColor: AppTheme.glassBg,
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppTheme.glassBorder),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style:
                const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }
}

class _GoogleConnectionCard extends StatelessWidget {
  final CreateWorkflowState state;
  final Future<void> Function() onConnect;
  final Future<void> Function() onCheck;
  final Future<void> Function() onDisconnect;

  const _GoogleConnectionCard({
    required this.state,
    required this.onConnect,
    required this.onCheck,
    required this.onDisconnect,
  });

  @override
  Widget build(BuildContext context) {
    final connected = state.googleSheetsConnected;

    return GlassCard(
      padding: const EdgeInsets.all(14),
      borderColor: connected
          ? AppTheme.neonGreen.withOpacity(0.45)
          : AppTheme.neonCyan.withOpacity(0.3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                connected ? Icons.check_circle : Icons.link,
                color: connected ? AppTheme.neonGreen : AppTheme.neonCyan,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                connected ? 'Google Connected' : 'Google Account Required',
                style: TextStyle(
                  color: connected ? AppTheme.neonGreen : AppTheme.neonCyan,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Use external browser to connect. Then return and tap "I\'ve connected".',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 11),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _actionButton(
                label: connected ? 'Reconnect' : 'Connect Google',
                color: AppTheme.neonCyan,
                loading: state.isConnectingGoogle,
                onTap: onConnect,
              ),
              _actionButton(
                label: "I've connected",
                color: AppTheme.neonGreen,
                loading: state.isCheckingGoogleStatus,
                onTap: onCheck,
              ),
              if (connected)
                _actionButton(
                  label: 'Disconnect',
                  color: AppTheme.errorColor,
                  loading: state.isCheckingGoogleStatus,
                  onTap: onDisconnect,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _actionButton({
    required String label,
    required Color color,
    required bool loading,
    required Future<void> Function() onTap,
  }) {
    return GestureDetector(
      onTap: loading ? null : () => onTap(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: color.withOpacity(0.14),
          border: Border.all(color: color.withOpacity(0.4)),
        ),
        child: loading
            ? const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppTheme.textPrimary,
                ),
              )
            : Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
      ),
    );
  }
}

class _OAuthStatusField extends StatelessWidget {
  final TemplateConfigField field;
  final CreateWorkflowState state;

  const _OAuthStatusField({required this.field, required this.state});

  @override
  Widget build(BuildContext context) {
    bool connected;
    String label;
    switch (field.oauthType) {
      case 'gmail':
        connected = state.gmailConnected;
        label = 'Gmail';
        break;
      case 'google_calendar':
        connected = state.googleCalendarConnected;
        label = 'Google Calendar';
        break;
      case 'google_sheets':
      default:
        connected = state.googleSheetsConnected;
        label = 'Google Sheets';
    }

    return GlassCard(
      padding: const EdgeInsets.all(12),
      borderColor: connected
          ? AppTheme.neonGreen.withOpacity(0.4)
          : AppTheme.neonOrange.withOpacity(0.35),
      backgroundColor: connected
          ? AppTheme.neonGreen.withOpacity(0.06)
          : AppTheme.neonOrange.withOpacity(0.07),
      child: Row(
        children: [
          Icon(
            connected ? Icons.check_circle : Icons.warning_amber,
            color: connected ? AppTheme.neonGreen : AppTheme.neonOrange,
            size: 16,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '$label ${connected ? 'connected' : 'not connected'}',
              style: TextStyle(
                color: connected ? AppTheme.neonGreen : AppTheme.neonOrange,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _KnowledgeSourceCard extends ConsumerWidget {
  final CreateWorkflowState state;

  const _KnowledgeSourceCard({required this.state});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(createWorkflowProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Knowledge Source',
          style: GoogleFonts.inter(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Upload files your assistant will use as context (PDF, DOCX, TXT, MD).',
          style: TextStyle(color: AppTheme.textSecondary, fontSize: 11),
        ),
        const SizedBox(height: 10),
        GestureDetector(
          onTap: () async {
            final result = await FilePicker.platform.pickFiles(
              type: FileType.custom,
              allowedExtensions: ['pdf', 'docx', 'txt', 'md'],
              allowMultiple: true,
            );

            if (result != null) {
              for (final path in result.paths) {
                if (path != null) {
                  notifier.addFile(File(path));
                }
              }
            }
          },
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 22),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.neonCyan.withOpacity(0.35)),
              color: AppTheme.neonCyan.withOpacity(0.06),
            ),
            child: Column(
              children: const [
                Icon(Icons.upload_file, color: AppTheme.neonCyan),
                SizedBox(height: 6),
                Text(
                  'Select Knowledge Files',
                  style: TextStyle(
                    color: AppTheme.neonCyan,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (state.selectedFiles.isNotEmpty) ...[
          const SizedBox(height: 10),
          ...state.selectedFiles.asMap().entries.map((entry) {
            final index = entry.key;
            final file = entry.value;
            final fileName = file.path.split('/').last;

            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: GlassCard(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Row(
                  children: [
                    const Icon(Icons.description_outlined,
                        color: AppTheme.textSecondary, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        fileName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => notifier.removeFile(index),
                      icon: const Icon(Icons.close,
                          color: AppTheme.errorColor, size: 16),
                      constraints: const BoxConstraints(),
                      padding: EdgeInsets.zero,
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ],
    );
  }
}
