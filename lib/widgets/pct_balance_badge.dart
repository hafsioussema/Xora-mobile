/// PCTT Balance Badge Widget
/// Displays the user's PCTT token balance with a neon green accent
/// Mirrors the web's TopBar PCTT badge

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';

class PctBalanceBadge extends StatelessWidget {
  final int balance;
  final VoidCallback? onTap;

  const PctBalanceBadge({
    Key? key,
    required this.balance,
    this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: AppTheme.neonGreen.withOpacity(0.08),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: AppTheme.neonGreen.withOpacity(0.25),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.monetization_on_outlined,
              color: AppTheme.neonGreen,
              size: 16,
            ),
            const SizedBox(width: 6),
            Text(
              '${_formatBalance(balance)} PCTT',
              style: GoogleFonts.jetBrainsMono(
                color: AppTheme.neonGreen,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatBalance(int value) {
    if (value >= 1000000) return '${(value / 1000000).toStringAsFixed(1)}M';
    if (value >= 1000) return '${(value / 1000).toStringAsFixed(1)}K';
    return value.toString();
  }
}
