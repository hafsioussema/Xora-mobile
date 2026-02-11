import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:promptchain_mobile/theme/app_theme.dart';

class SimulationPanel extends StatelessWidget {
  const SimulationPanel({super.key});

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
              const Text('Simulation Runner', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              Icon(LucideIcons.playCircle, color: AppTheme.neonGreen, size: 20),
            ],
          ),
          const SizedBox(height: 12),
          _buildScenario('Mint 1000 Tokens', '45,571 gas', true),
          _buildScenario('Transfer to Alice', '21,000 gas', true),
          _buildScenario('Burn exceeds balance', 'Reverted', false, isExpectedFailure: true),
        ],
      ),
    );
  }

  Widget _buildScenario(String name, String detail, bool success, {bool isExpectedFailure = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(
            success ? LucideIcons.checkCircle : (isExpectedFailure ? LucideIcons.checkCircle : LucideIcons.xCircle),
            color: success || isExpectedFailure ? AppTheme.neonGreen : AppTheme.neonMagenta,
            size: 16,
          ),
          const SizedBox(width: 8),
          Text(name, style: const TextStyle(color: Colors.white70, fontSize: 13)),
          const Spacer(),
          Text(detail, style: TextStyle(color: Colors.grey, fontSize: 11, fontFamily: 'JetBrainsMono')),
        ],
      ),
    );
  }
}
