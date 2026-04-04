import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/glass_card.dart';
import '../../../widgets/animated_background.dart';
import '../providers/workflow_providers.dart';
import '../widgets/workflow_card.dart';
import 'workflow_details_screen.dart';
import 'create_workflow_screen.dart';
import 'ai_workflow_creation_screen.dart';
import 'screenshot_sketch_workflow_screen.dart';

/// Workflows list screen matching the Stitch "Enhanced Mobile Workflows Dashboard".
/// Features: header with + button, 2×2 stats overview, and simplified workflow cards.
class WorkflowsScreen extends ConsumerWidget {
  const WorkflowsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workflowListAsync = ref.watch(workflowListProvider);

    return Scaffold(
      backgroundColor: AppTheme.bgPrimary,
      body: Stack(
        children: [
          const Positioned.fill(child: AnimatedBackground()),
          SafeArea(
            child: RefreshIndicator(
              onRefresh: () =>
                  ref.read(workflowListProvider.notifier).refresh(),
              color: AppTheme.neonCyan,
              backgroundColor: AppTheme.bgSecondary,
              child: CustomScrollView(
                slivers: [
                  // ─── HEADER ───
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      child: Row(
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
                              child: const Icon(Icons.arrow_back_ios_new,
                                  color: AppTheme.textSecondary, size: 16),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'My Workflows',
                              style: GoogleFonts.inter(
                                color: AppTheme.textPrimary,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          // + Button (matching Stitch design)
                          GestureDetector(
                            onTap: () => _openCreationModes(context),
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    AppTheme.neonCyan,
                                    AppTheme.neonPurple
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.add,
                                  color: Colors.white, size: 20),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // ─── STATS OVERVIEW (2×2 Grid) ───
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                      child: _buildStatsOverview(context, ref),
                    ),
                  ),

                  // ─── WORKFLOW LIST ───
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
                      child: Text(
                        'Your Workflows',
                        style: GoogleFonts.inter(
                          color: AppTheme.textSecondary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),

                  workflowListAsync.when(
                    data: (workflows) {
                      if (workflows.isEmpty) {
                        return SliverFillRemaining(
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.webhook,
                                    size: 64, color: AppTheme.textTertiary),
                                const SizedBox(height: 16),
                                Text(
                                  'No workflows yet',
                                  style:
                                      TextStyle(color: AppTheme.textSecondary),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Tap + to create from mobile',
                                  style: TextStyle(
                                      color: AppTheme.textTertiary,
                                      fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                        );
                      }
                      return SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final workflow = workflows[index];
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: WorkflowCard(
                                  workflow: workflow,
                                  onToggle: (value) {
                                    ref
                                        .read(workflowListProvider.notifier)
                                        .toggleWorkflow(workflow.id, value);
                                  },
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            WorkflowDetailsScreen(
                                                workflow: workflow),
                                      ),
                                    );
                                  },
                                ),
                              );
                            },
                            childCount: workflows.length,
                          ),
                        ),
                      );
                    },
                    loading: () => const SliverFillRemaining(
                      child: Center(
                        child:
                            CircularProgressIndicator(color: AppTheme.neonCyan),
                      ),
                    ),
                    error: (error, stack) => SliverFillRemaining(
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.error_outline,
                                color: AppTheme.errorColor, size: 48),
                            const SizedBox(height: 16),
                            Text(
                              'Failed to load workflows',
                              style: TextStyle(color: AppTheme.textSecondary),
                            ),
                            TextButton(
                              onPressed: () => ref
                                  .read(workflowListProvider.notifier)
                                  .refresh(),
                              child: const Text('Retry',
                                  style: TextStyle(color: AppTheme.neonCyan)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Bottom spacing
                  const SliverToBoxAdapter(child: SizedBox(height: 24)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 2×2 Stats Overview using real data from GET /workflows/summary-stats
  Widget _buildStatsOverview(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(summaryStatsProvider);
    final workflowListAsync = ref.watch(workflowListProvider);
    final totalAgents = workflowListAsync.value?.length ?? 0;

    return summaryAsync.when(
      data: (stats) => _buildStatsGrid(
        activeAgents: stats['activeAgents'] ?? 0,
        totalRuns: stats['totalRuns'] ?? 0,
        uptime: stats['uptime'] ?? 0,
        totalAgents: totalAgents,
      ),
      loading: () => _buildStatsGrid(
        activeAgents: 0,
        totalRuns: 0,
        uptime: 0,
        totalAgents: totalAgents,
        isLoading: true,
      ),
      error: (_, __) => _buildStatsGrid(
        activeAgents: 0,
        totalRuns: 0,
        uptime: 0,
        totalAgents: totalAgents,
      ),
    );
  }

  Widget _buildStatsGrid({
    required int activeAgents,
    required int totalRuns,
    required int uptime,
    required int totalAgents,
    bool isLoading = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Stats Overview',
          style: GoogleFonts.inter(
            color: AppTheme.textSecondary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _StatMiniCard(
                icon: Icons.smart_toy_outlined,
                iconColor: AppTheme.neonCyan,
                label: 'Active Bots',
                value: isLoading ? '...' : activeAgents.toString(),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatMiniCard(
                icon: Icons.auto_graph_rounded,
                iconColor: AppTheme.neonPurple,
                label: 'Total Runs',
                value: isLoading ? '...' : _formatNumber(totalRuns),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _StatMiniCard(
                icon: Icons.check_circle_outline,
                iconColor: AppTheme.neonGreen,
                label: 'Uptime %',
                value: isLoading ? '...' : '$uptime%',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatMiniCard(
                icon: Icons.people_outline,
                iconColor: AppTheme.neonOrange,
                label: 'Total Agents',
                value: totalAgents.toString(),
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _formatNumber(int n) {
    if (n >= 1000) {
      final s = n.toString();
      final buffer = StringBuffer();
      int count = 0;
      for (int i = s.length - 1; i >= 0; i--) {
        buffer.write(s[i]);
        count++;
        if (count % 3 == 0 && i > 0) buffer.write(',');
      }
      return buffer.toString().split('').reversed.join('');
    }
    return n.toString();
  }
}

void _openCreationModes(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppTheme.bgSecondary,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetContext) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Create Workflow',
              style: GoogleFonts.inter(
                color: AppTheme.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Choose how you want to start.',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 14),
            _CreationOptionTile(
              icon: Icons.dashboard_customize_outlined,
              color: AppTheme.neonCyan,
              title: 'Templates',
              subtitle: 'Start from a predefined automation template.',
              onTap: () {
                Navigator.pop(sheetContext);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const CreateWorkflowScreen(),
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
            _CreationOptionTile(
              icon: Icons.auto_awesome,
              color: AppTheme.neonPurple,
              title: 'AI Text Generation',
              subtitle: 'Describe your flow and get an AI-generated preview.',
              onTap: () {
                Navigator.pop(sheetContext);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AiWorkflowCreationScreen(),
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
            _CreationOptionTile(
              icon: Icons.draw,
              color: AppTheme.neonGreen,
              title: 'Screenshot / Sketch',
              subtitle: 'Upload or draw then convert to a workflow preview.',
              onTap: () {
                Navigator.pop(sheetContext);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ScreenshotSketchWorkflowScreen(),
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      );
    },
  );
}

class _CreationOptionTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _CreationOptionTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: GlassCard(
        padding: const EdgeInsets.all(12),
        borderColor: color.withOpacity(0.28),
        backgroundColor: color.withOpacity(0.08),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withOpacity(0.15),
                border: Border.all(color: color.withOpacity(0.45)),
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, color: color, size: 14),
          ],
        ),
      ),
    );
  }
}

/// Mini stat card for the Stats Overview section
class _StatMiniCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  const _StatMiniCard({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: AppTheme.textTertiary,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
