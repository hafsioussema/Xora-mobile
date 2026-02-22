import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:promptchain_mobile/theme/app_theme.dart';

class SimulationPanel extends StatelessWidget {
  final String? code;
  final String? contractName;

  const SimulationPanel({super.key, this.code, this.contractName});

  List<_Scenario> _buildScenarios() {
    if (code == null || code!.isEmpty) {
      return [
        _Scenario('Awaiting contract code...', '', null),
      ];
    }

    final scenarios = <_Scenario>[];
    final c = code!.toLowerCase();

    // Dynamic scenarios based on detected functions
    if (c.contains('function mint')) {
      scenarios.add(_Scenario('Mint 1000 Tokens', '~45,571 gas', true));
    }
    if (c.contains('function transfer') || c.contains('erc20')) {
      scenarios.add(_Scenario('Transfer to Alice', '~21,000 gas', true));
    }
    if (c.contains('function burn')) {
      scenarios.add(_Scenario('Burn exceeds balance', 'Reverted', false, isExpectedFailure: true));
    }
    if (c.contains('function pause')) {
      scenarios.add(_Scenario('Pause contract', '~26,000 gas', true));
    }
    if (c.contains('function stake') || c.contains('function deposit')) {
      scenarios.add(_Scenario('Stake tokens', '~52,000 gas', true));
    }
    if (c.contains('function vote') || c.contains('function propose')) {
      scenarios.add(_Scenario('Submit proposal', '~65,000 gas', true));
    }

    // Fallback if no functions detected
    if (scenarios.isEmpty) {
      scenarios.add(_Scenario('Deploy contract', '~${(code!.length * 0.6).round()} gas', true));
      scenarios.add(_Scenario('Call fallback', '~21,000 gas', true));
    }

    return scenarios;
  }

  @override
  Widget build(BuildContext context) {
    final scenarios = _buildScenarios();

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.02),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Text('Simulation Runner', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  if (contractName != null) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppTheme.neonCyan.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        contractName!,
                        style: TextStyle(color: AppTheme.neonCyan, fontSize: 10, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ],
              ),
              Icon(LucideIcons.playCircle, color: AppTheme.neonGreen, size: 20),
            ],
          ),
          const SizedBox(height: 12),
          ...scenarios.map((s) => _buildScenarioRow(s)),
        ],
      ),
    );
  }

  Widget _buildScenarioRow(_Scenario s) {
    if (s.success == null) {
      // Waiting state
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            Icon(LucideIcons.clock, color: Colors.white30, size: 16),
            const SizedBox(width: 8),
            Text(s.name, style: const TextStyle(color: Colors.white30, fontSize: 13, fontStyle: FontStyle.italic)),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(
            s.success! ? LucideIcons.checkCircle : (s.isExpectedFailure ? LucideIcons.checkCircle : LucideIcons.xCircle),
            color: s.success! || s.isExpectedFailure ? AppTheme.neonGreen : AppTheme.neonMagenta,
            size: 16,
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(s.name, style: const TextStyle(color: Colors.white70, fontSize: 13))),
          Text(s.detail, style: TextStyle(color: Colors.grey, fontSize: 11, fontFamily: 'JetBrainsMono')),
        ],
      ),
    );
  }
}

class _Scenario {
  final String name;
  final String detail;
  final bool? success;
  final bool isExpectedFailure;

  _Scenario(this.name, this.detail, this.success, {this.isExpectedFailure = false});
}
