import 'dart:math';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AnimatedBackground extends StatefulWidget {
  const AnimatedBackground({Key? key}) : super(key: key);

  @override
  State<AnimatedBackground> createState() => _AnimatedBackgroundState();
}

class _AnimatedBackgroundState extends State<AnimatedBackground>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final List<Particle> _particles = [];
  final Random _random = Random();

  // Configuration
  final int numberOfParticles = 40;
  final double connectionDistance = 120.0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(minutes: 2), // Long loop for smooth movement
    )..repeat();

    // Initialize particles
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initParticles(MediaQuery.of(context).size);
    });
  }

  void _initParticles(Size size) {
    _particles.clear();
    for (int i = 0; i < numberOfParticles; i++) {
      _particles.add(Particle(
        position: Offset(
          _random.nextDouble() * size.width,
          _random.nextDouble() * size.height,
        ),
        velocity: Offset(
          (_random.nextDouble() - 0.5) * 0.5,
          (_random.nextDouble() - 0.5) * 0.5,
        ),
        size: _random.nextDouble() * 3 + 1,
        color: i % 2 == 0 ? AppTheme.primaryColor : AppTheme.secondaryColor,
      ));
    }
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
        return SizedBox.expand(
          child: CustomPaint(
            painter: NeuralNetworkPainter(
              particles: _particles,
              connectionDistance: connectionDistance,
              onSizeDetected: (size) {
                 if (_particles.isEmpty) {
                   _initParticles(size);
                 }
              },
            ),
          ),
        );
      },
    );
  }
}

class Particle {
  Offset position;
  Offset velocity;
  double size;
  Color color;

  Particle({
    required this.position,
    required this.velocity,
    required this.size,
    required this.color,
  });

  void update(Size size) {
    position += velocity;

    // Bounce off edges
    if (position.dx < 0 || position.dx > size.width) {
      velocity = Offset(-velocity.dx, velocity.dy);
    }
    if (position.dy < 0 || position.dy > size.height) {
      velocity = Offset(velocity.dx, -velocity.dy);
    }
  }
}

class NeuralNetworkPainter extends CustomPainter {
  final List<Particle> particles;
  final double connectionDistance;
  final Function(Size)? onSizeDetected;

  NeuralNetworkPainter({
    required this.particles,
    required this.connectionDistance,
    this.onSizeDetected,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (onSizeDetected != null) {
      onSizeDetected!(size);
    }
    // 1. Draw Mesh Connections
    final paintLine = Paint()
      ..strokeWidth = 0.5
      ..style = PaintingStyle.stroke;

    for (int i = 0; i < particles.length; i++) {
      // Update particle position first
      particles[i].update(size);

      for (int j = i + 1; j < particles.length; j++) {
        final distance = (particles[i].position - particles[j].position).distance;

        if (distance < connectionDistance) {
          final opacity = (1 - (distance / connectionDistance)).clamp(0.0, 1.0);
          paintLine.color = AppTheme.primaryAccent.withOpacity(opacity * 0.3);
            canvas.drawLine(
            particles[i].position,
            particles[j].position,
            paintLine,
          );
        }
      }
    }

    // 2. Draw Particles
    for (var particle in particles) {
      final paintParticle = Paint()
        ..color = particle.color.withOpacity(0.6)
        ..style = PaintingStyle.fill;
      
      // Glow effect
      final paintGlow = Paint()
        ..color = particle.color.withOpacity(0.2)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);

      canvas.drawCircle(particle.position, particle.size + 2, paintGlow);
      canvas.drawCircle(particle.position, particle.size, paintParticle);
    }
  }

  @override
  bool shouldRepaint(covariant NeuralNetworkPainter oldDelegate) => true;
}
