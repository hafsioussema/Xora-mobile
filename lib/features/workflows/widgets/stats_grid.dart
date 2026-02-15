import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/glass_card.dart';
import '../models/workflow_model.dart';

/// 2x2 Stats Grid matching the Stitch "Advanced Workflow Analytics Dashboard" design.
/// Displays: Total Executions, Success Rate, Avg Latency, Error Count.
class StatsGrid extends StatelessWidget {
  final WorkflowStatsModel stats;

  const StatsGrid({Key? key, required this.stats}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Row 1: Total Executions + Success Rate
        Row(
          children: [
            Expanded(
              child: _StatCard(
                label: 'TOTAL EXECUTIONS',
                value: _formatNumber(stats.totalExecutions),
                trendText: '+12%',
                trendColor: AppTheme.neonGreen,
                icon: Icons.bar_chart_rounded,
                color: AppTheme.neonCyan,
                sparkColors: [AppTheme.neonCyan, AppTheme.neonPurple],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                label: 'SUCCESS RATE',
                value: '${stats.successRate}%',
                trendText: 'Stable',
                trendColor: AppTheme.neonGreen,
                icon: Icons.check_circle_outline,
                color: stats.successRate >= 90
                    ? AppTheme.neonGreen
                    : (stats.successRate >= 70
                        ? AppTheme.neonOrange
                        : AppTheme.errorColor),
                showMiniBar: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // Row 2: Avg Latency + Error Count
        Row(
          children: [
            Expanded(
              child: _StatCard(
                label: 'AVG LATENCY',
                value: _formatLatency(stats.avgLatencySeconds),
                trendText: '-40ms',
                trendColor: AppTheme.neonGreen,
                icon: Icons.speed_rounded,
                color: AppTheme.neonGreen,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                label: 'ERROR COUNT',
                value: stats.errorCount.toString(),
                trendText: stats.errorCount > 100 ? 'High' : 'Low',
                trendColor:
                    stats.errorCount > 100 ? AppTheme.errorColor : AppTheme.neonGreen,
                icon: Icons.error_outline_rounded,
                color: AppTheme.errorColor,
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// Format large numbers: 12402 → "12,402"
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

  /// Format latency: 0.547 → "547ms", 2.4 → "2.4s"
  String _formatLatency(double seconds) {
    if (seconds < 1) {
      return '${(seconds * 1000).round()}ms';
    }
    return '${seconds.toStringAsFixed(1)}s';
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final String trendText;
  final Color trendColor;
  final IconData icon;
  final Color color;
  final List<Color>? sparkColors;
  final bool showMiniBar;

  const _StatCard({
    required this.label,
    required this.value,
    required this.trendText,
    required this.trendColor,
    required this.icon,
    required this.color,
    this.sparkColors,
    this.showMiniBar = false,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: label + trend badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: AppTheme.textTertiary,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: trendColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  trendText,
                  style: TextStyle(
                    color: trendColor,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Big value
          Text(
            value,
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 28,
              fontWeight: FontWeight.bold,
              height: 1.0,
            ),
          ),
          const SizedBox(height: 8),
          // Mini sparkline or mini bar chart at bottom
          if (showMiniBar) _buildMiniBarIndicator() else _buildSparkline(),
        ],
      ),
    );
  }

  Widget _buildSparkline() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(7, (i) {
        final heights = [14.0, 20.0, 16.0, 22.0, 18.0, 24.0, 20.0];
        return Container(
          width: 4,
          height: heights[i],
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(2),
            gradient: LinearGradient(
              colors: sparkColors ?? [color, color.withOpacity(0.4)],
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
            ),
          ),
        );
      }),
    );
  }

  Widget _buildMiniBarIndicator() {
    return Row(
      children: [
        Expanded(flex: 4, child: _bar(AppTheme.neonGreen)),
        const SizedBox(width: 2),
        Expanded(flex: 3, child: _bar(AppTheme.neonGreen)),
        const SizedBox(width: 2),
        Expanded(flex: 4, child: _bar(AppTheme.neonGreen)),
        const SizedBox(width: 2),
        Expanded(flex: 2, child: _bar(AppTheme.neonOrange)),
        const SizedBox(width: 2),
        Expanded(flex: 1, child: _bar(AppTheme.errorColor)),
      ],
    );
  }

  Widget _bar(Color c) {
    return Container(
      height: 6,
      decoration: BoxDecoration(
        color: c,
        borderRadius: BorderRadius.circular(3),
      ),
    );
  }
}
