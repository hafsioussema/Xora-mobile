import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:promptchain_mobile/theme/app_theme.dart';
import 'package:flutter_animate/flutter_animate.dart';

class SecurityGates extends StatelessWidget {
  final int passedGates;
  const SecurityGates({super.key, required this.passedGates});

  @override
  Widget build(BuildContext context) {
    final gates = [
      'Intent Verification',
      'Vulnerability Scan',
      'Access Control Audit',
      'Automated Tests',
      'Gas Optimization',
      'Formal Verification',
    ];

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
              const Text('Security Gates', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: passedGates == gates.length 
                      ? AppTheme.neonGreen.withOpacity(0.2) 
                      : Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$passedGates/${gates.length}',
                  style: TextStyle(
                    color: passedGates == gates.length ? AppTheme.neonGreen : Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...gates.asMap().entries.map((entry) {
            final isPassed = entry.key < passedGates;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: 300.ms,
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: isPassed ? AppTheme.neonGreen : Colors.transparent,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isPassed ? AppTheme.neonGreen : Colors.grey,
                        width: 1.5,
                      ),
                    ),
                    child: isPassed 
                        ? const Icon(Icons.check, size: 10, color: Colors.black) 
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    entry.value,
                    style: TextStyle(
                      color: isPassed ? Colors.white : Colors.grey,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
