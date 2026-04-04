import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/animated_background.dart';
import '../../../widgets/glass_button.dart';
import '../../../widgets/glass_card.dart';
import '../models/workflow_model.dart';
import '../widgets/workflow_preview_widget.dart';
import 'workflow_details_screen.dart';
import 'workflows_screen.dart';

class WorkflowCreationResultScreen extends StatelessWidget {
  final WorkflowModel workflow;
  final String sourceLabel;

  const WorkflowCreationResultScreen({
    super.key,
    required this.workflow,
    required this.sourceLabel,
  });

  @override
  Widget build(BuildContext context) {
    final trigger = workflow.triggerType.toLowerCase();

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
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppTheme.neonGreen.withOpacity(0.12),
                          border: Border.all(
                              color: AppTheme.neonGreen.withOpacity(0.4)),
                        ),
                        child:
                            const Icon(Icons.check, color: AppTheme.neonGreen),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Workflow Created',
                              style: GoogleFonts.inter(
                                color: AppTheme.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 20,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '$sourceLabel flow completed successfully.',
                              style: const TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  GlassCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _row('Name', workflow.name),
                        const Divider(color: AppTheme.glassBorder, height: 18),
                        _row('Trigger', workflow.triggerType.toUpperCase()),
                        const Divider(color: AppTheme.glassBorder, height: 18),
                        _row('Template', workflow.templateId ?? 'manual'),
                        const Divider(color: AppTheme.glassBorder, height: 18),
                        _row('Status',
                            workflow.isActive ? 'Active' : 'Inactive'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  WorkflowPreviewWidget(
                    workflowJson: workflow.n8nWorkflowJson,
                    title: 'Workflow Preview',
                    height: 280,
                  ),
                  const SizedBox(height: 14),
                  if (trigger == 'whatsapp') _buildWhatsAppGuide(),
                  if (trigger == 'discord') _buildDiscordGuide(),
                  if (trigger == 'telegram') _buildTelegramGuide(),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: GlassButton(
                          text: 'Workflow Details',
                          onPressed: () {
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    WorkflowDetailsScreen(workflow: workflow),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: GlassButton(
                          text: 'Back To Workflows',
                          isOutlined: true,
                          onPressed: () {
                            Navigator.pushAndRemoveUntil(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const WorkflowsScreen()),
                              (route) => false,
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWhatsAppGuide() {
    final status = (workflow.webhookConfigStatus ?? 'pending').toLowerCase();
    String title = 'WhatsApp Setup';
    String message;
    Color accent;

    if (status == 'success') {
      message =
          'Webhook auto-configuration succeeded. Your number is ready to receive events.';
      accent = AppTheme.neonGreen;
    } else if (status == 'sandbox') {
      message =
          'Twilio Sandbox detected. Join your sandbox first, then verify inbound message webhook in Twilio Console.';
      accent = AppTheme.neonOrange;
    } else if (status == 'failed') {
      message =
          'Auto-configuration failed. Open Twilio Console and set incoming message webhook manually using your workflow webhook URL.';
      accent = AppTheme.errorColor;
    } else {
      message =
          'Webhook configuration is pending. If messages are not received, verify your Twilio webhook settings.';
      accent = AppTheme.neonCyan;
    }

    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: accent,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
          ),
          if (workflow.webhookId != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.bgSecondary.withOpacity(0.75),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.glassBorder),
              ),
              child: Text(
                'Webhook key: ${workflow.webhookId}',
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontFamily: 'Courier',
                  fontSize: 11,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDiscordGuide() {
    final inviteUrl = workflow.discordInviteUrl;
    final webhookSuffix = workflow.webhookId != null
        ? '/webhook/webhook-${workflow.webhookId}'
        : '/webhook/{WEBHOOK_ID}';

    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Discord Setup',
            style: TextStyle(
              color: AppTheme.neonPurple,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Next: invite your bot to server and make sure interactions endpoint points to your n8n webhook path.',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
          ),
          if (inviteUrl != null && inviteUrl.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.bgSecondary.withOpacity(0.75),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.glassBorder),
              ),
              child: Text(
                'Invite URL: $inviteUrl',
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontFamily: 'Courier',
                  fontSize: 11,
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppTheme.bgSecondary.withOpacity(0.75),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.glassBorder),
            ),
            child: Text(
              'Interactions endpoint path: $webhookSuffix',
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontFamily: 'Courier',
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTelegramGuide() {
    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: const Text(
        'Telegram bot deployed. Test it directly in Telegram and keep your bot token private.',
        style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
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
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
