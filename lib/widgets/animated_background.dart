import 'dart:math';
import 'package:flutter/material.dart';
import 'package:promptchain_mobile/theme/app_theme.dart';

class AnimatedBackground extends StatefulWidget {
  const AnimatedBackground({super.key});

  @override
  State<AnimatedBackground> createState() => _AnimatedBackgroundState();
}

class _AnimatedBackgroundState extends State<AnimatedBackground>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final List<Particle> _particles = [];
  final Random _random = Random();
  Size? _size;

  // Web-matched colors
  final List<Color> _colors = [
    const Color(0xFF00F0FF), // Neon Cyan
    const Color(0xFF8B5CF6), // Neon Purple
    const Color(0xFFFF006E), // Neon Magenta
    const Color(0xFF00FF87), // Neon Green
    const Color(0xFF3B82F6), // Neon Blue
  ];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10), // Arbitrary, we just need ticks
    )..repeat();

    _controller.addListener(_updateParticles);
  }

  void _initParticles(Size size) {
    _particles.clear();
    // Density: ~1 particle per 10000 sq pixels, capped at 50 for mobile perf
    final count = min((size.width * size.height) / 10000, 50).floor();
    
    for (int i = 0; i < count; i++) {
      _particles.add(Particle(
        position: Offset(
          _random.nextDouble() * size.width,
          _random.nextDouble() * size.height,
        ),
        velocity: Offset(
          (_random.nextDouble() - 0.5) * 0.5,
          (_random.nextDouble() - 0.5) * 0.5,
        ),
        radius: _random.nextDouble() * 2 + 1,
        baseColor: _colors[_random.nextInt(_colors.length)],
        opacity: _random.nextDouble() * 0.5 + 0.2,
        pulse: _random.nextDouble() * pi * 2,
        pulseSpeed: _random.nextDouble() * 0.05 + 0.02,
      ));
    }
  }

  void _updateParticles() {
    if (_size == null) return;
    
    for (var p in _particles) {
      // Update position
      p.position += p.velocity;
      
      // Update pulse
      p.pulse += p.pulseSpeed;

      // Bounce
      if (p.position.dx < 0 || p.position.dx > _size!.width) {
        p.velocity = Offset(-p.velocity.dx, p.velocity.dy);
      }
      if (p.position.dy < 0 || p.position.dy > _size!.height) {
        p.velocity = Offset(p.velocity.dx, -p.velocity.dy);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final newSize = Size(constraints.maxWidth, constraints.maxHeight);
        if (_size != newSize) {
          _size = newSize;
          _initParticles(_size!);
        }
        
        return Container(
          color: AppTheme.bgPrimary, // Ensures consistent deep space background
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return CustomPaint(
                painter: ParticlePainter(
                  particles: _particles,
                  connectionDistance: 130.0,
                ),
                size: Size.infinite,
              );
            },
          ),
        );
      },
    );
  }
}

class Particle {
  Offset position;
  Offset velocity;
  double radius;
  Color baseColor;
  double opacity;
  double pulse;
  double pulseSpeed;

  Particle({
    required this.position,
    required this.velocity,
    required this.radius,
    required this.baseColor,
    required this.opacity,
    required this.pulse,
    required this.pulseSpeed,
  });
}

class ParticlePainter extends CustomPainter {
  final List<Particle> particles;
  final double connectionDistance;

  ParticlePainter({
    required this.particles,
    required this.connectionDistance,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (int i = 0; i < particles.length; i++) {
      final p = particles[i];
      final pulseEffect = sin(p.pulse) * 0.3 + 1.0; // 0.7 to 1.3 scale
      final currentRadius = p.radius * pulseEffect;

      // Draw connections
      for (int j = i + 1; j < particles.length; j++) {
        final p2 = particles[j];
        final dist = (p.position - p2.position).distance;

        if (dist < connectionDistance) {
          final lineOpacity = (1 - (dist / connectionDistance)).clamp(0.0, 1.0) * 0.15;
          final linePaint = Paint()
            ..color = p.baseColor.withValues(alpha: lineOpacity)
            ..strokeWidth = 0.5 + (lineOpacity * 1.5); // Thicker if closer
          
          canvas.drawLine(p.position, p2.position, linePaint);
        }
      }

      // Draw Glow
      final glowPaint = Paint()
        ..color = p.baseColor.withValues(alpha: p.opacity * 0.3 * pulseEffect)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
      canvas.drawCircle(p.position, currentRadius * 3, glowPaint);

      // Draw Core
      final corePaint = Paint()
        ..color = p.baseColor.withValues(alpha: p.opacity * pulseEffect);
      canvas.drawCircle(p.position, currentRadius, corePaint);
    }
  }

  @override
  bool shouldRepaint(covariant ParticlePainter oldDelegate) => true;
}
