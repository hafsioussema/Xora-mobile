import 'package:flutter/material.dart';
import 'package:promptchain_mobile/theme/app_theme.dart';

class CodePreview extends StatelessWidget {
  final String code;
  const CodePreview({super.key, required this.code});

  @override
  Widget build(BuildContext context) {
    // Determine lines to render based on screen height or scroll view
    final lines = code.split('\n');
    
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(width: 10, height: 10, decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle)),
              const SizedBox(width: 8),
              Container(width: 10, height: 10, decoration: const BoxDecoration(color: Colors.amber, shape: BoxShape.circle)),
              const SizedBox(width: 8),
              Container(width: 10, height: 10, decoration: const BoxDecoration(color: Colors.green, shape: BoxShape.circle)),
              const Spacer(),
              const Text('GeneratedContract.sol', style: TextStyle(color: Colors.grey, fontSize: 12)),
            ],
          ),
          const Divider(color: Colors.white10),
          ...lines.take(15).map((line) => Text(
            line,
            style: const TextStyle(
              fontFamily: 'JetBrainsMono',
              color: AppTheme.neonCyan, // Simplified highlighting
              fontSize: 12,
            ),
          )),
        ],
      ),
    );
  }
}
