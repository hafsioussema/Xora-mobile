import 'dart:math';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class HolographicCore extends StatefulWidget {
  final double size;

  const HolographicCore({
    Key? key,
    this.size = 200,
  }) : super(key: key);

  @override
  State<HolographicCore> createState() => _HolographicCoreState();
}

class _HolographicCoreState extends State<HolographicCore>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return CustomPaint(
          size: Size(widget.size, widget.size),
          painter: DataCorePainter(
            animationValue: _controller.value,
          ),
        );
      },
    );
  }
}

class DataCorePainter extends CustomPainter {
  final double animationValue;

  DataCorePainter({required this.animationValue});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    final paintGlow = Paint()
      ..color = AppTheme.primaryColor.withOpacity(0.1)
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20);

    canvas.drawCircle(center, radius * 0.8, paintGlow);

    // Draw rotating rings (simulated 3D)
    _drawRing(canvas, center, radius * 0.9, animationValue * 2 * pi, AppTheme.secondaryColor);
    _drawRing(canvas, center, radius * 0.7, -animationValue * 2 * pi * 0.8, AppTheme.primaryColor);
    _drawRing(canvas, center, radius * 0.5, animationValue * 2 * pi * 1.5, Colors.white);

    // Draw Center Core (The "Brain")
    final corePaint = Paint()
      ..color = AppTheme.primaryAccent
      ..style = PaintingStyle.fill;
    
    // Pulsing effect
    final pulseScale = 1.0 + sin(animationValue * 4 * pi) * 0.1;
    canvas.drawCircle(center, radius * 0.2 * pulseScale, corePaint);
    
    // Draw wireframe box (Tesseract simulation) inside
    _drawTesseract(canvas, center, radius * 0.3, animationValue * 2 * pi);
  }

  void _drawRing(Canvas canvas, Offset center, double radius, double angle, Color color) {
    final paint = Paint()
      ..color = color.withOpacity(0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    // Ellipse to simulate 3D tilt
    final rect = Rect.fromCenter(
      center: center,
      width: radius * 2,
      height: radius * 2 * cos(pi / 3), // Tilt factor
    );

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    canvas.translate(-center.dx, -center.dy);
    canvas.drawOval(rect, paint);
    
    // Draw logic nodes on ring
    final nodePaint = Paint()..color = color..style = PaintingStyle.fill;
    final nodeX = center.dx + radius * cos(0);
    final nodeY = center.dy + (radius * cos(pi / 3)) * sin(0);
    // Simplified node drawing requires clearer math which is complex for simple arc rotation context
    // Skipping nodes for cleaner look
    
    canvas.restore();
  }

  void _drawTesseract(Canvas canvas, Offset center, double size, double angle) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    // Simple rotating square acting as inner core
    final rect = Rect.fromCenter(center: center, width: size, height: size);
    
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-angle * 2); 
    canvas.translate(-center.dx, -center.dy);
    canvas.drawRect(rect, paint);
    canvas.rotate(pi/4);
     canvas.drawRect(Rect.fromCenter(center: center, width: size * 0.7, height: size * 0.7), paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant DataCorePainter oldDelegate) => true;
}
