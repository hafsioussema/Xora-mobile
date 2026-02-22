import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class GlassButton extends StatelessWidget {
  final String text;
  final VoidCallback onPressed;
  final bool isOutlined;
  final Gradient? gradient;
  final IconData? icon;
  final double width;
  final double height;

  const GlassButton({
    Key? key,
    required this.text,
    required this.onPressed,
    this.isOutlined = false,
    this.gradient,
    this.icon,
    this.width = double.infinity,
    this.height = 50,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: gradient ??
            (isOutlined
                ? null
                : const LinearGradient(
                    colors: [AppTheme.neonCyan, AppTheme.neonPurple],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )),
        border: isOutlined
            ? Border.all(color: AppTheme.neonCyan.withOpacity(0.5))
            : null,
        boxShadow: isOutlined
            ? null
            : [
                BoxShadow(
                  color: AppTheme.neonCyan.withOpacity(0.3),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(12),
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                ],
                Text(
                  text,
                  style: TextStyle(
                    color: isOutlined ? AppTheme.neonCyan : Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
