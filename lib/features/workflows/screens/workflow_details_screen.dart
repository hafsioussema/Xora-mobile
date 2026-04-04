import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/animated_background.dart';
import '../../../widgets/glass_card.dart';
import '../models/workflow_model.dart';
import '../providers/workflow_providers.dart';
import '../widgets/execution_chart.dart';
import '../widgets/knowledge_base_section.dart';
import '../widgets/stats_grid.dart';
import '../widgets/workflow_preview_widget.dart';
import 'credentials_screen.dart';

class WorkflowDetailsScreen extends ConsumerStatefulWidget {
  final WorkflowModel workflow;

  const WorkflowDetailsScreen({super.key, required this.workflow});

  @override
  ConsumerState<WorkflowDetailsScreen> createState() =>
      _WorkflowDetailsScreenState();
}

class _WorkflowDetailsScreenState extends ConsumerState<WorkflowDetailsScreen> {
  String _range = '24h';

  @override
  Widget build(BuildContext context) {
    final workflowListAsync = ref.watch(workflowListProvider);
    final workflow = workflowListAsync.value?.firstWhere(
          (item) => item.id == widget.workflow.id,
          orElse: () => widget.workflow,
        ) ??
        widget.workflow;

    final statsAsync =
        ref.watch(workflowStatsProvider((id: workflow.id, range: _range)));
    final executionsAsync = ref.watch(workflowExecutionsProvider(workflow.id));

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
                  _topBar(context),
                  const SizedBox(height: 14),
                  _workflowHeader(workflow),
                  const SizedBox(height: 14),
                  if (workflow.hasPreviewNodes)
                    WorkflowPreviewWidget(
                      workflowJson: workflow.n8nWorkflowJson,
                      title: 'Workflow Preview',
                      height: 300,
                    )
                  else
                    GlassCard(
                      padding: const EdgeInsets.all(14),
                      child: const Text(
                        'No n8n JSON preview available for this workflow yet.',
                        style: TextStyle(
                            color: AppTheme.textSecondary, fontSize: 12),
                      ),
                    ),
                  const SizedBox(height: 14),
                  _quickActions(workflow),
                  const SizedBox(height: 14),
                  statsAsync.when(
                    data: (stats) => StatsGrid(stats: stats),
                    loading: () => const SizedBox(
                      height: 160,
                      child: Center(
                        child:
                            CircularProgressIndicator(color: AppTheme.neonCyan),
                      ),
                    ),
                    error: (_, __) => _errorBox('Failed to load stats.'),
                  ),
                  const SizedBox(height: 14),
                  _chartCard(statsAsync),
                  const SizedBox(height: 14),
                  _executionsCard(executionsAsync),
                  const SizedBox(height: 14),
                  if (workflow.templateId?.contains('rag') ?? false) ...[
                    KnowledgeBaseSection(workflowId: workflow.id),
                    const SizedBox(height: 14),
                  ],
                  _versionsCard(workflow.id),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _topBar(BuildContext context) {
    return Row(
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
            'Workflow Details',
            style: GoogleFonts.jetBrainsMono(
              color: AppTheme.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _workflowHeader(WorkflowModel workflow) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                workflow.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  color: AppTheme.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  _statusBadge(
                    workflow.isActive ? 'ACTIVE' : 'INACTIVE',
                    workflow.isActive
                        ? AppTheme.neonGreen
                        : AppTheme.textTertiary,
                  ),
                  const SizedBox(width: 8),
                  _statusBadge(
                    workflow.triggerType.toUpperCase(),
                    AppTheme.neonCyan,
                  ),
                ],
              ),
            ],
          ),
        ),
        _actionChip(
          icon: workflow.isActive ? Icons.pause : Icons.play_arrow,
          label: workflow.isActive ? 'Pause' : 'Resume',
          color: workflow.isActive ? AppTheme.neonOrange : AppTheme.neonCyan,
          onTap: () => _toggle(workflow),
        ),
        const SizedBox(width: 8),
        _actionChip(
          icon: Icons.delete_outline,
          label: 'Delete',
          color: AppTheme.errorColor,
          onTap: () => _confirmDelete(workflow),
        ),
      ],
    );
  }

  Widget _quickActions(WorkflowModel workflow) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _actionChip(
          icon: Icons.account_tree_outlined,
          label: 'Version History',
          color: AppTheme.neonPurple,
          onTap: () => _openVersionHistory(workflow.id),
        ),
        _actionChip(
          icon: Icons.vpn_key_outlined,
          label: 'Credentials',
          color: AppTheme.neonOrange,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CredentialsScreen()),
            );
          },
        ),
      ],
    );
  }

  Widget _chartCard(AsyncValue<WorkflowStatsModel> statsAsync) {
    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Execution Volume Trends',
                  style: GoogleFonts.jetBrainsMono(
                    color: AppTheme.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: AppTheme.glassBg,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.glassBorder),
                ),
                child: Row(
                  children: [
                    _rangeChip('24H', '24h'),
                    _rangeChip('7D', '7d'),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 210,
            child: statsAsync.when(
              data: (stats) => ExecutionChart(
                data: stats.executionTrends,
                is7D: _range == '7d',
              ),
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppTheme.neonCyan),
              ),
              error: (_, __) => _errorBox('Failed to load chart.'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _executionsCard(
      AsyncValue<List<ExecutionHistoryModel>> executionsAsync) {
    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Recent Executions',
                style: GoogleFonts.inter(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
              const Text(
                'Last 10',
                style: TextStyle(color: AppTheme.textTertiary, fontSize: 10),
              ),
            ],
          ),
          const SizedBox(height: 12),
          executionsAsync.when(
            data: (executions) {
              if (executions.isEmpty) {
                return const Text(
                  'No executions yet.',
                  style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                );
              }

              return Column(
                children: executions.take(6).map((execution) {
                  final success = execution.isSuccess;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: (success
                                    ? AppTheme.neonGreen
                                    : AppTheme.errorColor)
                                .withOpacity(0.12),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: (success
                                      ? AppTheme.neonGreen
                                      : AppTheme.errorColor)
                                  .withOpacity(0.3),
                            ),
                          ),
                          child: Text(
                            success ? 'SUCCESS' : 'FAILED',
                            style: TextStyle(
                              color: success
                                  ? AppTheme.neonGreen
                                  : AppTheme.errorColor,
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _formatTimestamp(execution.startedAt),
                            style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              );
            },
            loading: () => const Center(
              child: CircularProgressIndicator(color: AppTheme.neonCyan),
            ),
            error: (_, __) => _errorBox('Failed to load executions.'),
          ),
        ],
      ),
    );
  }

  Widget _versionsCard(String workflowId) {
    final versionsAsync = ref.watch(workflowVersionsProvider(workflowId));

    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Versions',
                style: GoogleFonts.inter(
                  color: AppTheme.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              GestureDetector(
                onTap: () => _openVersionHistory(workflowId),
                child: const Text(
                  'Open',
                  style: TextStyle(
                    color: AppTheme.neonCyan,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          versionsAsync.when(
            data: (versions) {
              if (versions.isEmpty) {
                return const Text(
                  'No saved versions yet.',
                  style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                );
              }

              final latest = versions.first;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Latest: v${latest.versionNumber} - ${latest.message}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatTimestamp(latest.createdAt),
                    style: const TextStyle(
                        color: AppTheme.textTertiary, fontSize: 11),
                  ),
                ],
              );
            },
            loading: () => const SizedBox(
              height: 28,
              child: Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppTheme.neonCyan,
                ),
              ),
            ),
            error: (_, __) => _errorBox('Failed to load versions.'),
          ),
        ],
      ),
    );
  }

  Future<void> _toggle(WorkflowModel workflow) async {
    try {
      await ref
          .read(workflowListProvider.notifier)
          .toggleWorkflow(workflow.id, !workflow.isActive);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            workflow.isActive ? 'Workflow paused' : 'Workflow resumed',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update workflow: $e')),
      );
    }
  }

  Future<void> _confirmDelete(WorkflowModel workflow) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppTheme.backgroundDark,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppTheme.glassBorder),
          ),
          title: Text(
            'Delete workflow?',
            style: GoogleFonts.inter(color: AppTheme.textPrimary),
          ),
          content: Text(
            'This action cannot be undone for "${workflow.name}".',
            style: const TextStyle(color: AppTheme.textSecondary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel',
                  style: TextStyle(color: AppTheme.textSecondary)),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete',
                  style: TextStyle(color: AppTheme.errorColor)),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await ref.read(workflowListProvider.notifier).deleteWorkflow(workflow.id);
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Workflow deleted.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to delete workflow: $e')),
      );
    }
  }

  Future<void> _openVersionHistory(String workflowId) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.bgSecondary,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return FractionallySizedBox(
          heightFactor: 0.82,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: _VersionHistorySheet(workflowId: workflowId),
          ),
        );
      },
    );
  }

  Widget _actionChip({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withOpacity(0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 14),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
      ),
    );
  }

  Widget _rangeChip(String label, String value) {
    final selected = _range == value;
    return GestureDetector(
      onTap: () => setState(() => _range = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? AppTheme.neonCyan.withOpacity(0.14)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? AppTheme.neonCyan : AppTheme.textTertiary,
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _errorBox(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Text(
          message,
          style: const TextStyle(color: AppTheme.neonOrange, fontSize: 12),
        ),
      ),
    );
  }

  String _formatTimestamp(DateTime dt) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[dt.month - 1]} ${dt.day}, '
        '${dt.hour.toString().padLeft(2, '0')}:'
        '${dt.minute.toString().padLeft(2, '0')}';
  }
}

class _VersionHistorySheet extends ConsumerWidget {
  final String workflowId;

  const _VersionHistorySheet({required this.workflowId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final versionsAsync = ref.watch(workflowVersionsProvider(workflowId));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Version History',
              style: GoogleFonts.inter(
                color: AppTheme.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            IconButton(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close, color: AppTheme.textSecondary),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Expanded(
          child: versionsAsync.when(
            data: (versions) {
              if (versions.isEmpty) {
                return const Center(
                  child: Text(
                    'No versions available yet.',
                    style: TextStyle(color: AppTheme.textSecondary),
                  ),
                );
              }

              return ListView.separated(
                itemCount: versions.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final version = versions[index];
                  return GlassCard(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'v${version.versionNumber}',
                              style: const TextStyle(
                                color: AppTheme.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (version.isCurrent)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppTheme.neonGreen.withOpacity(0.16),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                      color:
                                          AppTheme.neonGreen.withOpacity(0.4)),
                                ),
                                child: const Text(
                                  'Current',
                                  style: TextStyle(
                                    color: AppTheme.neonGreen,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            const Spacer(),
                            Text(
                              _format(version.createdAt),
                              style: const TextStyle(
                                color: AppTheme.textTertiary,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          version.message,
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            _mini('+${version.nodesAdded}', AppTheme.neonGreen),
                            const SizedBox(width: 6),
                            _mini('-${version.nodesRemoved}',
                                AppTheme.errorColor),
                            const SizedBox(width: 6),
                            _mini('~${version.connectionsChanged}',
                                AppTheme.neonOrange),
                            const Spacer(),
                            TextButton(
                              onPressed: version.isCurrent
                                  ? null
                                  : () async {
                                      try {
                                        await ref
                                            .read(workflowRepositoryProvider)
                                            .restoreWorkflowVersion(
                                              workflowId: workflowId,
                                              versionId: version.id,
                                            );
                                        ref.invalidate(workflowVersionsProvider(
                                            workflowId));
                                        ref
                                            .read(workflowListProvider.notifier)
                                            .refresh();
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                  'Restored to v${version.versionNumber}'),
                                            ),
                                          );
                                        }
                                      } catch (e) {
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content:
                                                  Text('Restore failed: $e'),
                                            ),
                                          );
                                        }
                                      }
                                    },
                              child: const Text('Restore'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              );
            },
            loading: () => const Center(
              child: CircularProgressIndicator(color: AppTheme.neonCyan),
            ),
            error: (error, _) => Center(
              child: Text(
                'Failed to load versions: $error',
                style: const TextStyle(color: AppTheme.errorColor),
              ),
            ),
          ),
        ),
      ],
    );
  }

  String _format(DateTime dt) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[dt.month - 1]} ${dt.day} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  Widget _mini(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
