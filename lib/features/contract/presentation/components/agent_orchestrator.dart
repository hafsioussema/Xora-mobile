import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:promptchain_mobile/theme/app_theme.dart';
import 'package:flutter_animate/flutter_animate.dart';

class AgentOrchestrator extends StatefulWidget {
  final bool isActive;
  const AgentOrchestrator({super.key, required this.isActive});

  @override
  State<AgentOrchestrator> createState() => _AgentOrchestratorState();
}

class _AgentOrchestratorState extends State<AgentOrchestrator> {
  final List<String> _logs = [];
  final List<DateTime> _timestamps = [];
  
  @override
  void didUpdateWidget(AgentOrchestrator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      // Clear old logs when a new generation starts
      _logs.clear();
      _timestamps.clear();
      _startSimulation();
    }
  }

  void _startSimulation() async {
    final events = [
      'Coordinator: Analyzing intent...',
      'Analyzer: Intent validated (97%)',
      'Generator: Selecting template ERC20',
      'Generator: Drafting smart contract...',
      'Security: Running static analysis...',
      'Optimizer: Optimizing gas usage...',
    ];

    for (var event in events) {
      if (!mounted) return;
      await Future.delayed(1.seconds);
      if (!mounted) return;
      setState(() {
        _logs.insert(0, event);
        _timestamps.insert(0, DateTime.now());
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isActive && _logs.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.blue.withValues(alpha: 0.1),
            Colors.purple.withValues(alpha: 0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(LucideIcons.bot, size: 16, color: AppTheme.neonCyan),
              const SizedBox(width: 8),
              const Text('Agent Orchestration (A2A)', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              const Spacer(),
              if (widget.isActive)
                const SizedBox(
                  width: 12, height: 12,
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.neonCyan),
                ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 100,
            child: ListView.builder(
              itemCount: _logs.length,
              itemBuilder: (context, index) {
                final log = _logs[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: [
                      Text(
                        '${_timestamps[index].hour.toString().padLeft(2, '0')}:${_timestamps[index].minute.toString().padLeft(2, '0')}:${_timestamps[index].second.toString().padLeft(2, '0')}',
                        style: const TextStyle(color: Colors.grey, fontSize: 10, fontFamily: 'JetBrainsMono'),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          log,
                          style: TextStyle(
                            color: log.contains('Error') ? AppTheme.neonMagenta : AppTheme.neonCyan,
                            fontSize: 12,
                            fontFamily: 'JetBrainsMono'
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ).animate().fadeIn().slideX(),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
