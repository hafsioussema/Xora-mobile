import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:promptchain_mobile/theme/app_theme.dart';
import 'package:flutter_animate/flutter_animate.dart';

class OptimizerPanel extends StatefulWidget {
  const OptimizerPanel({super.key});

  @override
  State<OptimizerPanel> createState() => _OptimizerPanelState();
}

class _OptimizerPanelState extends State<OptimizerPanel> {
  final List<Map<String, dynamic>> _optimizations = [
    {'id': '1', 'title': 'Pack storage variables', 'impact': 'High', 'gas': '~15k', 'applied': false},
    {'id': '2', 'title': 'Use custom errors', 'impact': 'Medium', 'gas': '~8k', 'applied': false},
    {'id': '3', 'title': 'Unchecked loop increment', 'impact': 'Low', 'gas': '~2k', 'applied': false},
  ];

  void _apply(int index) {
    setState(() {
      _optimizations[index]['applied'] = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.02),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(LucideIcons.zap, size: 16, color: AppTheme.neonCyan),
                  const SizedBox(width: 8),
                  const Text('AI Optimizer', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTheme.neonCyan.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${_optimizations.length} suggestions',
                  style: const TextStyle(color: AppTheme.neonCyan, fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _optimizations.length,
            itemBuilder: (context, index) {
              final opt = _optimizations[index];
              final isApplied = opt['applied'] as bool;
              
              return AnimatedContainer(
                duration: 300.ms,
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isApplied ? AppTheme.neonGreen.withOpacity(0.1) : Colors.white.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isApplied ? AppTheme.neonGreen.withOpacity(0.3) : Colors.transparent,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(opt['title'], style: const TextStyle(color: Colors.white, fontSize: 13)),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              _buildImpactBadge(opt['impact']),
                              const SizedBox(width: 8),
                              Text('-${opt['gas']} gas', style: const TextStyle(color: Colors.grey, fontSize: 11)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (isApplied)
                      const Row(
                        children: [
                          Icon(LucideIcons.check, size: 14, color: AppTheme.neonGreen),
                          SizedBox(width: 4),
                          Text('Applied', style: TextStyle(color: AppTheme.neonGreen, fontSize: 11)),
                        ],
                      ).animate().fadeIn()
                    else
                      InkWell(
                        onTap: () => _apply(index),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Row(
                            children: [
                              Text('Apply', style: TextStyle(color: Colors.white, fontSize: 11)),
                              SizedBox(width: 4),
                              Icon(LucideIcons.arrowRight, size: 12, color: Colors.white),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildImpactBadge(String impact) {
    Color color;
    switch (impact) {
      case 'High': color = Colors.redAccent; break;
      case 'Medium': color = Colors.amber; break;
      default: color = Colors.blue;
    }
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(impact, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }
}
