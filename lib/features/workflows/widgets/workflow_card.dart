import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/glass_card.dart';
import '../models/workflow_model.dart';

/// Simplified workflow card matching the Stitch design.
/// Shows: Trigger icon + Name + Type badge + ON/OFF toggle.
class WorkflowCard extends StatelessWidget {
  final WorkflowModel workflow;
  final ValueChanged<bool> onToggle;
  final VoidCallback onTap;

  const WorkflowCard({
    Key? key,
    required this.workflow,
    required this.onToggle,
    required this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Determine icon and color based on trigger type
    IconData triggerIcon;
    Color iconColor;
    String typeLabel;

    switch (workflow.triggerType.toLowerCase()) {
      case 'telegram':
        triggerIcon = Icons.telegram;
        iconColor = const Color(0xFF29B6F6); // Telegram blue
        typeLabel = 'TELEGRAM';
        break;
      case 'whatsapp':
        triggerIcon = Icons.chat;
        iconColor = AppTheme.neonGreen;
        typeLabel = 'WHATSAPP';
        break;
      case 'webhook':
        triggerIcon = Icons.webhook;
        iconColor = AppTheme.neonPurple;
        typeLabel = 'WEBHOOK';
        break;
      case 'schedule':
      case 'cron':
        triggerIcon = Icons.timer;
        iconColor = AppTheme.neonOrange;
        typeLabel = 'SCHEDULE';
        break;
      default:
        triggerIcon = Icons.bolt;
        iconColor = AppTheme.neonCyan;
        typeLabel = workflow.triggerType.toUpperCase();
    }

    return GestureDetector(
      onTap: onTap,
      child: GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            // Trigger type icon
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: iconColor.withOpacity(0.25)),
              ),
              child: Icon(triggerIcon, color: iconColor, size: 22),
            ),
            const SizedBox(width: 14),
            // Name + Type label
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    workflow.name,
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: iconColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      typeLabel,
                      style: TextStyle(
                        color: iconColor,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // ON / OFF toggle matching Stitch design (teal toggle)
            Transform.scale(
              scale: 0.85,
              child: Switch(
                value: workflow.isActive,
                onChanged: onToggle,
                activeColor: AppTheme.neonCyan,
                activeTrackColor: AppTheme.neonCyan.withOpacity(0.35),
                inactiveThumbColor: AppTheme.textTertiary,
                inactiveTrackColor: AppTheme.glassBg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
