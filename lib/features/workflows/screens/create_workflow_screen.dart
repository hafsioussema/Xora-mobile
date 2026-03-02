import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:file_picker/file_picker.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/glass_button.dart';
import '../../../widgets/glass_card.dart';
import '../../../widgets/command_list_widget.dart';
import '../../../widgets/animated_background.dart';
import '../models/template_model.dart';
import '../providers/create_workflow_provider.dart';

class CreateWorkflowScreen extends ConsumerStatefulWidget {
  const CreateWorkflowScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<CreateWorkflowScreen> createState() => _CreateWorkflowScreenState();
}

class _CreateWorkflowScreenState extends ConsumerState<CreateWorkflowScreen> {
  final PageController _pageController = PageController();

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(createWorkflowProvider.notifier).loadTemplates());
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextPage() {
    final notifier = ref.read(createWorkflowProvider.notifier);
    if (notifier.state.currentStep < 2) {
      notifier.nextStep();
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _prevPage() {
    final notifier = ref.read(createWorkflowProvider.notifier);
    if (notifier.state.currentStep > 0) {
      notifier.previousStep();
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      Navigator.pop(context);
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
                _buildHeader(state.currentStep),
                Expanded(
                  child: PageView(
                    controller: _pageController,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      _Step1Setup(state: state),
                      _Step2Configure(state: state),
                      _Step3Deploy(state: state),
                    ],
                  ),
                ),
                _buildFooter(state),
              ],
            ),
          ),

          if (state.isLoading)
            Container(
              color: Colors.black54,
              child: const Center(
                child: CircularProgressIndicator(color: AppTheme.neonCyan),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHeader(int currentStep) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back_ios, color: AppTheme.textSecondary, size: 20),
                onPressed: _prevPage,
              ),
              Expanded(
                child: Text(
                  'New AI Agent',
                  style: GoogleFonts.inter(
                    color: AppTheme.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(width: 40), // Balance back button
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              _buildStepIndicator(0, 'Setup', currentStep),
              _buildStepLine(0, currentStep),
              _buildStepIndicator(1, 'Config', currentStep),
              _buildStepLine(1, currentStep),
              _buildStepIndicator(2, 'Launch', currentStep),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStepIndicator(int step, String label, int currentStep) {
    final isActive = step == currentStep;
    final isCompleted = step < currentStep;

    return Expanded(
      child: Column(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isCompleted || isActive ? AppTheme.neonCyan : Colors.transparent,
              border: Border.all(
                color: isCompleted || isActive ? AppTheme.neonCyan : AppTheme.glassBorder,
              ),
            ),
            child: Center(
              child: isCompleted
                  ? const Icon(Icons.check, size: 16, color: Colors.black)
                  : Text(
                      '${step + 1}',
                      style: TextStyle(
                        color: isActive ? Colors.black : AppTheme.textSecondary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              color: isActive || isCompleted ? AppTheme.neonCyan : AppTheme.textSecondary,
              fontSize: 12,
              fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepLine(int step, int currentStep) {
    final isCompleted = step < currentStep;
    return Expanded(
      child: Container(
        height: 2,
        color: isCompleted ? AppTheme.neonCyan : AppTheme.glassBorder,
      ),
    );
  }

  Widget _buildFooter(CreateWorkflowState state) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppTheme.glassBorder)),
        color: AppTheme.glassBg,
      ),
      child: Row(
        children: [
          if (state.currentStep > 0)
            Expanded(
              child: GlassButton(
                text: 'Back',
                onPressed: _prevPage,
                isOutlined: true,
              ),
            ),
          if (state.currentStep > 0) const SizedBox(width: 16),
          Expanded(
            child: GlassButton(
              text: state.currentStep == 2 ? 'Launch Agent' : 'Continue',
              onPressed: () async {
                if (state.currentStep == 2) {
                  final result = await ref.read(createWorkflowProvider.notifier).createWorkflow();
                  if (result != null && mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Agent deployed successfully! 🚀')),
                    );
                  } else if (state.error != null && mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(state.error!)),
                    );
                  }
                } else {
                  _nextPage();
                }
              },
              gradient: state.currentStep == 2
                  ? const LinearGradient(colors: [AppTheme.neonGreen, AppTheme.neonCyan])
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────
// Step 1 — Setup: Name, Platform, Template
// ─────────────────────────────────────────────────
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
            'Bot Identity',
            style: GoogleFonts.inter(color: AppTheme.textSecondary, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          TextField(
            onChanged: notifier.updateName,
            style: const TextStyle(color: AppTheme.textPrimary),
            decoration: InputDecoration(
              hintText: 'e.g. Support Assistant',
              hintStyle: const TextStyle(color: AppTheme.textTertiary),
              filled: true,
              fillColor: AppTheme.glassBg,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppTheme.glassBorder),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppTheme.glassBorder),
              ),
            ),
          ),

          const SizedBox(height: 24),
          Text(
            'Select Platform',
            style: GoogleFonts.inter(color: AppTheme.textSecondary, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),

          // ─── Platform Selector ───
          Row(
            children: [
              _PlatformTab(
                icon: Icons.telegram,
                label: 'Telegram',
                subtitle: 'Direct',
                color: const Color(0xFF0088CC),
                isSelected: state.triggerType == 'telegram',
                onTap: () => notifier.changePlatform('telegram'),
              ),
              const SizedBox(width: 8),
              _PlatformTab(
                icon: Icons.chat,
                label: 'WhatsApp',
                subtitle: 'Twilio',
                color: const Color(0xFF25D366),
                isSelected: state.triggerType == 'whatsapp',
                onTap: () => notifier.changePlatform('whatsapp'),
              ),
              const SizedBox(width: 8),
              _PlatformTab(
                icon: Icons.discord,
                label: 'Discord',
                subtitle: 'Direct',
                color: const Color(0xFF5865F2),
                isSelected: state.triggerType == 'discord',
                onTap: () => notifier.changePlatform('discord'),
              ),
            ],
          ),

          const SizedBox(height: 24),
          Text(
            'Select Template',
            style: GoogleFonts.inter(color: AppTheme.textSecondary, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          state.templates.isEmpty
              ? const Center(child: Text('No templates found', style: TextStyle(color: AppTheme.textTertiary)))
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: state.templates.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final tpl = state.templates[index];
                    final isSelected = state.templateId == tpl.id;
                    return GestureDetector(
                      onTap: () => notifier.selectTemplate(tpl.id),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isSelected ? AppTheme.neonCyan.withOpacity(0.1) : AppTheme.glassBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected ? AppTheme.neonCyan : AppTheme.glassBorder,
                          ),
                        ),
                        child: Row(
                          children: [
                            Text(tpl.icon, style: const TextStyle(fontSize: 24)),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    tpl.name,
                                    style: GoogleFonts.inter(
                                      color: AppTheme.textPrimary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    tpl.description,
                                    style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            if (isSelected)
                              const Icon(Icons.check_circle, color: AppTheme.neonCyan),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────
// Platform Tab Button
// ─────────────────────────────────────────────────
class _PlatformTab extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  const _PlatformTab({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          decoration: BoxDecoration(
            color: isSelected ? color.withOpacity(0.15) : AppTheme.glassBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? color : AppTheme.glassBorder,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(icon, color: isSelected ? color : AppTheme.textSecondary, size: 22),
              const SizedBox(height: 6),
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? color : AppTheme.textPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(
                  color: isSelected ? color.withOpacity(0.7) : AppTheme.textTertiary,
                  fontSize: 10,
                ),
              ),
              if (isSelected)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Icon(Icons.check_circle, color: color, size: 16),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────
// Step 2 — Configure: Dynamic fields from template
// ─────────────────────────────────────────────────
class _Step2Configure extends ConsumerWidget {
  final CreateWorkflowState state;

  const _Step2Configure({required this.state});

  bool _shouldHideField(String? templateId, String key) {
    if (templateId == null) return false;

    // Fields that are auto-populated or not relevant for each template
    final hiddenFields = <String, List<String>>{
      // Telegram
      'telegram-faq': ['SHEET_NAME', 'sheetName'],
      'telegram-lead-collector': ['SHEET_NAME', 'sheetName', 'NOTIFICATION_EMAIL', 'ADMIN_EMAIL'],
      'telegram-appointment': ['NOTIFICATION_EMAIL'],
      // WhatsApp
      'whatsapp-faq': ['SHEET_NAME', 'sheetName'],
      'whatsapp-lead-collector': ['SHEET_NAME', 'sheetName', 'NOTIFICATION_EMAIL', 'ADMIN_EMAIL'],
      'whatsapp-appointment': ['NOTIFICATION_EMAIL'],
      // Discord
      'discord-faq': ['SHEET_NAME', 'sheetName'],
      'discord-lead-collector': ['SHEET_NAME', 'sheetName', 'NOTIFICATION_EMAIL', 'ADMIN_EMAIL'],
      'discord-appointment': ['NOTIFICATION_EMAIL'],
    };

    return hiddenFields[templateId]?.contains(key) ?? false;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(createWorkflowProvider.notifier);
    final selectedTemplate = state.templates.isEmpty
        ? null
        : state.templates.firstWhere((t) => t.id == state.templateId, orElse: () => state.templates.first);

    // If no templates loaded yet, show loading or empty
    if (selectedTemplate == null) return const SizedBox();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Configuration',
            style: GoogleFonts.inter(color: AppTheme.textSecondary, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          const Text(
            'Customize your agent behavior below.',
            style: TextStyle(color: AppTheme.textTertiary, fontSize: 13),
          ),
          const SizedBox(height: 24),

          if (selectedTemplate.supportsKnowledgeBase)
            _buildKnowledgeBaseConfiguration(context, ref, state, notifier)
          else if (selectedTemplate.configFields.isEmpty)
            _buildSystemPromptInput(notifier)
          else
            ...selectedTemplate.configFields.map((field) {
              // Skip hidden fields
              if (_shouldHideField(state.templateId, field.key)) {
                return const SizedBox.shrink();
              }

              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (field.type != 'commandList' && !field.requiresOAuth)
                      Text(
                        field.label,
                        style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w500),
                      ),
                    if (field.type != 'commandList' && !field.requiresOAuth)
                      const SizedBox(height: 8),

                    _buildFieldInput(context, ref, field, notifier),
                  ],
                ),
              );
            }).toList(),
        ],
      ),
    );
  }

  Widget _buildFieldInput(
    BuildContext context,
    WidgetRef ref,
    TemplateConfigField field,
    CreateWorkflowNotifier notifier
  ) {
    // 1. Dropdown (Select)
    if (field.type == 'select' && field.options != null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: AppTheme.glassBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.glassBorder),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: state.metadata[field.key] ?? field.defaultValue ?? field.options!.first,
            dropdownColor: AppTheme.cardSurface,
            style: const TextStyle(color: AppTheme.textPrimary),
            isExpanded: true,
            icon: const Icon(Icons.arrow_drop_down, color: AppTheme.textSecondary),
            items: field.options!.map((opt) {
              return DropdownMenuItem(value: opt, child: Text(opt));
            }).toList(),
            onChanged: (val) {
              if (val != null) notifier.updateMetadata(field.key, val);
            },
          ),
        ),
      );
    }

    // 2. OAuth Connection Buttons (Google Sheets, Calendar, Gmail)
    if (field.requiresOAuth || ['googleSheet', 'googleCalendar'].contains(field.type)) {
      if (field.requiresOAuth) {
        bool isConnected = false;
        VoidCallback onTap = () {};
        String label = 'Connect';

        if (field.oauthType == 'google_sheets') {
          isConnected = state.googleSheetsConnected;
          onTap = notifier.toggleGoogleSheetsConnection;
          label = 'Connect Google Sheets';
        } else if (field.oauthType == 'gmail') {
          isConnected = state.gmailConnected;
          onTap = notifier.toggleGmailConnection;
          label = 'Connect Gmail';
        } else if (field.oauthType == 'google_calendar') {
          isConnected = state.googleCalendarConnected;
          onTap = notifier.toggleGoogleCalendarConnection;
          label = 'Connect Google Calendar';
        }

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: _ConnectButton(
            label: label,
            isConnected: isConnected,
            onTap: () {
               onTap();
               if (!isConnected) {
                 ScaffoldMessenger.of(context).showSnackBar(
                   const SnackBar(content: Text('Connected to Google Account successfully')),
                 );
               }
            },
          ),
        );
      }
    }

    // 3. Command List
    if (field.type == 'commandList') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            field.label,
            style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w500),
          ),
           const SizedBox(height: 8),
          CommandListWidget(
            initialItems: (state.metadata[field.key] as List?) ?? (field.defaultValue as List?) ?? [],
            onChanged: (items) => notifier.updateMetadata(field.key, items),
          ),
        ],
      );
    }

    // 4. Text / Textarea / Number (Default)
    final isTextArea = field.type == 'textarea';
    return TextField(
      onChanged: (val) => notifier.updateMetadata(field.key, val),
      controller: TextEditingController(text: state.metadata[field.key]?.toString())
        ..selection = TextSelection.fromPosition(
          TextPosition(offset: (state.metadata[field.key]?.toString() ?? '').length)
        ),
      maxLines: isTextArea ? 4 : 1,
      keyboardType: field.type == 'number' ? TextInputType.number : TextInputType.text,
      style: const TextStyle(color: AppTheme.textPrimary),
      decoration: InputDecoration(
        hintText: field.placeholder,
        hintStyle: const TextStyle(color: AppTheme.textTertiary),
        filled: true,
        fillColor: AppTheme.glassBg,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.glassBorder),
        ),
      ),
    );
  }

  Widget _buildSystemPromptInput(CreateWorkflowNotifier notifier) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('System Prompt', style: TextStyle(color: AppTheme.textPrimary)),
        const SizedBox(height: 8),
        TextField(
          onChanged: notifier.updatePrompt,
          maxLines: 6,
          style: const TextStyle(color: AppTheme.textPrimary),
          decoration: InputDecoration(
            hintText: 'You are a helpful assistant...',
            hintStyle: const TextStyle(color: AppTheme.textTertiary),
            filled: true,
            fillColor: AppTheme.glassBg,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ],
    );
  }

  Widget _buildKnowledgeBaseConfiguration(
    BuildContext context,
    WidgetRef ref,
    CreateWorkflowState state,
    CreateWorkflowNotifier notifier,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Knowledge Source',
          style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        const Text(
          'Upload documents that your agent will use to answer questions.',
          style: TextStyle(color: AppTheme.textTertiary, fontSize: 13),
        ),
        const SizedBox(height: 16),
        
        // Pick files button
        InkWell(
          onTap: () async {
            final result = await FilePicker.platform.pickFiles(
              type: FileType.custom,
              allowedExtensions: ['pdf', 'docx', 'txt', 'md'],
              allowMultiple: true,
            );
            
            if (result != null) {
              for (var path in result.paths) {
                if (path != null) {
                  notifier.addFile(File(path));
                }
              }
            }
          },
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 32),
            decoration: BoxDecoration(
              color: AppTheme.glassBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.neonCyan.withOpacity(0.3), width: 1),
            ),
            child: Column(
              children: [
                Icon(LucideIcons.uploadCloud, color: AppTheme.neonCyan, size: 32),
                const SizedBox(height: 12),
                Text(
                  'Upload Documents',
                  style: GoogleFonts.inter(color: AppTheme.textPrimary, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 4),
                const Text(
                  'PDF, DOCX, TXT, MD (Max 10MB)',
                  style: TextStyle(color: AppTheme.textTertiary, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
        
        if (state.selectedFiles.isNotEmpty) ...[
          const SizedBox(height: 24),
          Text(
            'Selected Files (${state.selectedFiles.length})',
            style: const TextStyle(color: AppTheme.textSecondary, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: state.selectedFiles.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final file = state.selectedFiles[index];
              final fileName = file.path.split('/').last;
              
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: AppTheme.cardSurface.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(LucideIcons.fileText, color: AppTheme.textSecondary, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        fileName,
                        style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(LucideIcons.x, color: Colors.redAccent, size: 18),
                      onPressed: () => notifier.removeFile(index),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}

class _ConnectButton extends StatelessWidget {
  final String label;
  final bool isConnected;
  final VoidCallback onTap;

  const _ConnectButton({
    Key? key,
    required this.label,
    required this.isConnected,
    required this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: isConnected ? null : onTap, // Disable tap if already connected
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        decoration: BoxDecoration(
          color: isConnected ? AppTheme.neonGreen.withOpacity(0.15) : AppTheme.glassBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isConnected ? AppTheme.neonGreen.withOpacity(0.5) : AppTheme.neonCyan.withOpacity(0.5),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isConnected ? Icons.check_circle : Icons.link,
              color: isConnected ? AppTheme.neonGreen : AppTheme.neonCyan,
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              isConnected ? 'Connected' : label,
              style: TextStyle(
                color: isConnected ? AppTheme.neonGreen : AppTheme.neonCyan,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────
// Step 3 — Deploy: Platform-specific credentials
// ─────────────────────────────────────────────────
class _Step3Deploy extends ConsumerWidget {
  final CreateWorkflowState state;

  const _Step3Deploy({required this.state});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(createWorkflowProvider.notifier);
    final templateName = state.templates.isEmpty
        ? 'Unknown'
        : state.templates.firstWhere((t) => t.id == state.templateId, orElse: () => state.templates.first).name;

    final platformLabel = state.triggerType == 'whatsapp'
        ? 'WhatsApp'
        : state.triggerType == 'discord'
            ? 'Discord'
            : 'Telegram';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.neonGreen.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.neonGreen.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.rocket_launch, color: AppTheme.neonGreen),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    state.triggerType == 'whatsapp'
                        ? 'Almost ready! Provide your Twilio credentials.'
                        : state.triggerType == 'discord'
                            ? 'Almost ready! Provide your Discord bot details.'
                            : 'Almost ready! Connect your Telegram bot to launch.',
                    style: const TextStyle(color: AppTheme.neonGreen, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Platform-specific credential inputs
          if (state.triggerType == 'whatsapp') ...[
            _buildCredentialField(
              label: 'Twilio Account SID',
              hint: 'ACxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx',
              onChanged: notifier.updateTwilioAccountSid,
              icon: Icons.key,
            ),
            _buildCredentialField(
              label: 'Twilio Auth Token',
              hint: 'xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx',
              onChanged: notifier.updateTwilioAuthToken,
              icon: Icons.vpn_key,
              isPassword: true,
            ),
            _buildCredentialField(
              label: 'WhatsApp Number',
              hint: 'whatsapp:+14155238886',
              onChanged: notifier.updateWhatsappNumber,
              icon: Icons.phone,
              helpText: 'From your Twilio Console (format: whatsapp:+1234567890)',
            ),
          ] else if (state.triggerType == 'discord') ...[
            _buildCredentialField(
              label: 'Bot Token',
              hint: 'MTEz...',
              onChanged: notifier.updateDiscordBotToken,
              icon: Icons.vpn_key,
              isPassword: true,
            ),
            _buildCredentialField(
              label: 'Application ID',
              hint: '123456789012345678',
              onChanged: notifier.updateDiscordApplicationId,
              icon: Icons.tag,
            ),
            _buildCredentialField(
              label: 'Public Key',
              hint: '64-character hex string',
              onChanged: notifier.updateDiscordPublicKey,
              icon: Icons.security,
              helpText: 'From Discord Developer Portal → General Information',
            ),
          ] else ...[
            _buildCredentialField(
              label: 'Telegram Bot Token',
              hint: '123456:ABC-DEF1234ghIkl-zyx57W2v1u123ew11',
              onChanged: notifier.updateToken,
              icon: Icons.vpn_key,
              helpText: 'Get this from @BotFather on Telegram',
            ),
          ],

          const SizedBox(height: 32),
          Text(
            'Summary',
            style: GoogleFonts.inter(color: AppTheme.textSecondary, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          GlassCard(
            child: Column(
              children: [
                _buildSummaryRow('Name', state.name),
                const Divider(color: AppTheme.glassBorder),
                _buildSummaryRow('Platform', platformLabel),
                const Divider(color: AppTheme.glassBorder),
                _buildSummaryRow('Template', templateName),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCredentialField({
    required String label,
    required String hint,
    required ValueChanged<String> onChanged,
    required IconData icon,
    bool isPassword = false,
    String? helpText,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          TextField(
            onChanged: onChanged,
            obscureText: isPassword,
            style: const TextStyle(color: AppTheme.textPrimary, fontFamily: 'Courier'),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(color: AppTheme.textTertiary),
              filled: true,
              fillColor: AppTheme.glassBg,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              prefixIcon: Icon(icon, color: AppTheme.textSecondary),
            ),
          ),
          if (helpText != null) ...[
            const SizedBox(height: 4),
            Text(
              helpText,
              style: const TextStyle(color: AppTheme.textTertiary, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppTheme.textSecondary)),
          Text(value, style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
