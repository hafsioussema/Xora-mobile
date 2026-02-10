import 'dart:async';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class PremiumBackgroundFX extends StatefulWidget {
  const PremiumBackgroundFX({Key? key}) : super(key: key);

  @override
  State<PremiumBackgroundFX> createState() => _PremiumBackgroundFXState();
}

class _PremiumBackgroundFXState extends State<PremiumBackgroundFX> with TickerProviderStateMixin {
  late AnimationController _scanlineController;
  late AnimationController _orbController;

  @override
  void initState() {
    super.initState();
    _scanlineController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();

    _orbController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();
  }

  @override
  void dispose() {
    _scanlineController.dispose();
    _orbController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenHeight = constraints.maxHeight;
        final screenWidth = constraints.maxWidth;

        return Stack(
          children: [
            // 1. Parallax Orbs
            AnimatedBuilder(
              animation: _orbController,
              builder: (context, _) {
                return Stack(
                  children: [
                    _buildOrb(
                      color: AppTheme.neonCyan.withOpacity(0.12),
                      size: 350,
                      offset: Offset(-50 + 30 * _orbController.value, 100 + 40 * (1 - _orbController.value)),
                    ),
                    _buildOrb(
                      color: AppTheme.neonPurple.withOpacity(0.08),
                      size: 450,
                      offset: Offset(screenWidth - 250 - 50 * _orbController.value, 350 + 60 * _orbController.value),
                    ),
                    _buildOrb(
                      color: AppTheme.neonMagenta.withOpacity(0.06),
                      size: 300,
                      offset: Offset(50 + 40 * (1 - _orbController.value), screenHeight - 250 - 30 * _orbController.value),
                    ),
                  ],
                );
              },
            ),

            // 2. Static Grid Overlay
            Positioned.fill(
              child: Opacity(
                opacity: 0.03,
                child: CustomPaint(
                  painter: GridPainter(),
                ),
              ),
            ),

            // 3. Scanline Effect
            AnimatedBuilder(
              animation: _scanlineController,
              builder: (context, _) {
                return Positioned(
                  top: _scanlineController.value * screenHeight,
                  left: 0,
                  right: 0,
                  child: Container(
                    height: 2,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.transparent,
                          AppTheme.neonCyan.withOpacity(0.08),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),

            // 4. Bottom Fade Gradient (Fix for "cut" look)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 300,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      AppTheme.bgPrimary.withOpacity(0.5),
                      AppTheme.bgPrimary,
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildOrb({required Color color, required double size, required Offset offset}) {
    return Positioned(
      left: offset.dx,
      top: offset.dy,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: color,
              blurRadius: 80,
              spreadRadius: 20,
            ),
          ],
        ),
      ),
    );
  }
}

class GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 0.5;

    const double spacing = 40.0;

    for (double i = 0; i < size.width; i += spacing) {
      canvas.drawLine(Offset(i, 0), Offset(i, size.height), paint);
    }
    for (double i = 0; i < size.height; i += spacing) {
      canvas.drawLine(Offset(0, i), Offset(size.width, i), paint);
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
