import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/glass_card.dart';
import '../../../widgets/animated_background.dart';
import '../models/workflow_model.dart';
import '../providers/workflow_providers.dart';
import '../widgets/execution_chart.dart';
import '../widgets/stats_grid.dart';
import '../widgets/knowledge_base_section.dart';

/// Workflow Details Screen matching the Stitch "Advanced Workflow Analytics Dashboard".
class WorkflowDetailsScreen extends ConsumerStatefulWidget {
  final WorkflowModel workflow;

  const WorkflowDetailsScreen({Key? key, required this.workflow}) : super(key: key);

  @override
  ConsumerState<WorkflowDetailsScreen> createState() =>
      _WorkflowDetailsScreenState();
}

class _WorkflowDetailsScreenState extends ConsumerState<WorkflowDetailsScreen> {
  String _range = '24h';

  @override
  Widget build(BuildContext context) {
    final workflowListAsync = ref.watch(workflowListProvider);
    // Get the latest version of this workflow from the list provider
    final workflow = workflowListAsync.value?.firstWhere(
          (w) => w.id == widget.workflow.id,
          orElse: () => widget.workflow,
        ) ??
        widget.workflow;

    final statsAsync = ref.watch(
        workflowStatsProvider((id: workflow.id, range: _range)));
    final executionsAsync = ref.watch(
        workflowExecutionsProvider(workflow.id));

    return Scaffold(
      backgroundColor: AppTheme.bgPrimary,
      body: Stack(
        children: [
          const Positioned.fill(child: AnimatedBackground()),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ─── BACK + TITLE HEADER ───
                  _buildTopHeader(context),
                  const SizedBox(height: 16),

                  // ─── WORKFLOW NAME + STATUS + ACTIONS ───
                  _buildWorkflowHeader(workflow),
                  const SizedBox(height: 20),

                  // ─── 2×2 STATS GRID ───
                  statsAsync.when(
                    data: (stats) => StatsGrid(stats: stats),
                    loading: () => const SizedBox(
                      height: 180,
                      child: Center(
                          child: CircularProgressIndicator(color: AppTheme.neonCyan)),
                    ),
                    error: (err, _) => _buildErrorPlaceholder('Failed to load stats'),
                  ),
                  const SizedBox(height: 20),

                  // ─── EXECUTION VOLUME TRENDS (BAR CHART) ───
                  _buildChartSection(statsAsync),
                  const SizedBox(height: 20),

                  // ─── RECENT EXECUTIONS TABLE ───
                  _buildRecentExecutions(executionsAsync),
                  const SizedBox(height: 20),

                  // ─── KNOWLEDGE BASE (RAG ONLY) ───
                  if (workflow.templateId?.contains('rag') ?? false) ...[
                    KnowledgeBaseSection(workflowId: workflow.id),
                    const SizedBox(height: 24),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ────────────────────────────────────────────────
  // UI BUILDERS
  // ────────────────────────────────────────────────

  Widget _buildTopHeader(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppTheme.glassBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.glassBorder),
            ),
            child: const Icon(Icons.arrow_back_ios_new, color: AppTheme.textSecondary, size: 16),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            'Workflow Analytics',
            style: GoogleFonts.jetBrainsMono(
              color: AppTheme.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWorkflowHeader(WorkflowModel workflow) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                workflow.name,
                style: GoogleFonts.inter(
                  color: AppTheme.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: workflow.isActive
                      ? AppTheme.neonGreen.withOpacity(0.15)
                      : AppTheme.glassBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: workflow.isActive
                        ? AppTheme.neonGreen.withOpacity(0.4)
                        : AppTheme.glassBorder,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: workflow.isActive
                            ? AppTheme.neonGreen
                            : AppTheme.textTertiary,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      workflow.isActive ? 'Active' : 'Inactive',
                      style: TextStyle(
                        color: workflow.isActive
                            ? AppTheme.neonGreen
                            : AppTheme.textTertiary,
                        fontWeight: FontWeight.w600,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        _buildActionButton(
          workflow.isActive ? Icons.pause_rounded : Icons.play_arrow_rounded,
          workflow.isActive ? 'Pause' : 'Resume',
          workflow.isActive ? AppTheme.neonOrange : AppTheme.neonCyan,
          () => _handleToggle(workflow),
        ),
        const SizedBox(width: 8),
        _buildActionButton(
          Icons.delete_outline_rounded,
          'Delete',
          AppTheme.errorColor,
          () => _showDeleteConfirmation(context, workflow),
        ),
      ],
    );
  }

  Future<void> _handleToggle(WorkflowModel workflow) async {
    try {
      await ref
          .read(workflowListProvider.notifier)
          .toggleWorkflow(workflow.id, !workflow.isActive);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            workflow.isActive ? 'Workflow deactivated' : 'Workflow activated',
          ),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update workflow: $e')),
      );
    }
  }

  void _showDeleteConfirmation(BuildContext context, WorkflowModel workflow) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.backgroundDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppTheme.glassBorder),
        ),
        title: Text(
          'Delete Workflow',
          style: GoogleFonts.inter(color: AppTheme.textPrimary),
        ),
        content: Text(
          'Are you sure you want to delete "${workflow.name}"? This action cannot be undone.',
          style: TextStyle(color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('CANCEL', style: TextStyle(color: AppTheme.textTertiary)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context); // Close dialog
              _handleDelete(workflow);
            },
            child: const Text('DELETE', style: TextStyle(color: AppTheme.errorColor)),
          ),
        ],
      ),
    );
  }

  Future<void> _handleDelete(WorkflowModel workflow) async {
    try {
      // Show loading indicator or handle state
      await ref.read(workflowListProvider.notifier).deleteWorkflow(workflow.id);
      if (mounted) {
        Navigator.pop(context); // Go back after deletion
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Workflow deleted successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to delete workflow: $e')),
        );
      }
    }
  }

  Widget _buildActionButton(IconData icon, String label, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 14),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChartSection(AsyncValue<WorkflowStatsModel> statsAsync) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'EXECUTION VOLUME TRENDS',
                      style: GoogleFonts.jetBrainsMono(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Activity over the last ${_range == '24h' ? '24 hours' : '7 days'}.',
                      style: TextStyle(color: AppTheme.textTertiary, fontSize: 10),
                    ),
                  ],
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
                    _buildRangeButton('24H', '24h'),
                    _buildRangeButton('7D', '7d'),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 200,
            child: statsAsync.when(
              data: (stats) => ExecutionChart(
                data: stats.executionTrends,
                is7D: _range == '7d',
              ),
              loading: () => const Center(
                  child: CircularProgressIndicator(color: AppTheme.neonCyan)),
              error: (err, _) => _buildErrorPlaceholder('Failed to load chart'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentExecutions(AsyncValue<List<ExecutionHistoryModel>> executionsAsync) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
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
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              Text(
                'Last 10',
                style: TextStyle(color: AppTheme.textTertiary, fontSize: 10),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Table header
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Text('STATUS', style: _tableHeaderStyle()),
                ),
              ),
              const SizedBox(width: 40),
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('TIMESTAMP', style: _tableHeaderStyle()),
                ),
              ),
            ],
          ),
          const Divider(color: AppTheme.glassBorder, height: 20),
          // Table rows
          executionsAsync.when(
            data: (executions) {
              if (executions.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: Text(
                      'No executions recorded yet',
                      style: TextStyle(color: AppTheme.textTertiary, fontSize: 12),
                    ),
                  ),
                );
              }
              return Column(
                children: executions.take(5).map((exec) {
                  return _buildExecutionRow(exec);
                }).toList(),
              );
            },
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                  child: CircularProgressIndicator(
                      color: AppTheme.neonCyan, strokeWidth: 2)),
            ),
            error: (_, __) => _buildErrorPlaceholder('Failed to load history'),
          ),
          const SizedBox(height: 12),
          Center(
            child: GestureDetector(
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Full history coming soon')),
                );
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  border: Border.all(color: AppTheme.glassBorder),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'VIEW HISTORY DETAILS',
                  style: GoogleFonts.jetBrainsMono(
                    color: AppTheme.textSecondary,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.0,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExecutionRow(ExecutionHistoryModel exec) {
    final statusColor = exec.isSuccess ? AppTheme.neonGreen : AppTheme.errorColor;
    final statusLabel = exec.isSuccess ? 'Success' : 'Failed';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: statusColor.withOpacity(0.25)),
                ),
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 40),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                _formatTimestamp(exec.startedAt),
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  TextStyle _tableHeaderStyle() {
    return GoogleFonts.jetBrainsMono(
      color: AppTheme.textTertiary,
      fontSize: 9,
      fontWeight: FontWeight.bold,
      letterSpacing: 0.5,
    );
  }

  Widget _buildRangeButton(String label, String value) {
    final isSelected = _range == value;
    return GestureDetector(
      onTap: () => setState(() => _range = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.neonCyan.withOpacity(0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? AppTheme.neonCyan : AppTheme.textTertiary,
            fontWeight: FontWeight.bold,
            fontSize: 11,
          ),
        ),
      ),
    );
  }

  Widget _buildErrorPlaceholder(String msg) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(Icons.warning_amber_rounded, color: AppTheme.neonOrange, size: 28),
            const SizedBox(height: 8),
            Text(msg, style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  String _formatTimestamp(DateTime dt) {
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[dt.month - 1]} ${dt.day}, '
        '${dt.hour.toString().padLeft(2, '0')}:'
        '${dt.minute.toString().padLeft(2, '0')}';
  }
}
