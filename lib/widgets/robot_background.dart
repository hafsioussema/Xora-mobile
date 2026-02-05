import 'package:flutter/material.dart';
import 'dart:math' as math;

/// Widget Robot 3D Inspiré de ChainGPT
/// Robot futuriste avec des couleurs vibrantes et des animations fluides
class RobotBackground extends StatefulWidget {
  final double opacity;
  final bool animate;

  const RobotBackground({
    Key? key,
    this.opacity = 0.7,
    this.animate = true,
  }) : super(key: key);

  @override
  State<RobotBackground> createState() => _RobotBackgroundState();
}

class _RobotBackgroundState extends State<RobotBackground>
    with TickerProviderStateMixin {
  late AnimationController _floatingController;
  late AnimationController _eyeBlinkController;
  late AnimationController _headTiltController;

  @override
  void initState() {
    super.initState();
    
    // Animation de flottaison (haut/bas)
    _floatingController = AnimationController(
      duration: const Duration(seconds: 4),
      vsync: this,
    )..repeat(reverse: true);

    // Clignotement des yeux
    _eyeBlinkController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat();

    // Inclinaison de la tête
    _headTiltController = AnimationController(
      duration: const Duration(seconds: 5),
      vsync: this,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _floatingController.dispose();
    _eyeBlinkController.dispose();
    _headTiltController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([
        _floatingController,
        _eyeBlinkController,
        _headTiltController,
      ]),
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, _floatingController.value * 20 - 10),
          child: Transform.rotate(
            angle: _headTiltController.value * 0.1 - 0.05,
            child: CustomPaint(
              painter: RobotPainter(
                floatingValue: _floatingController.value,
                eyeBlinkValue: _eyeBlinkController.value,
                headTiltValue: _headTiltController.value,
                opacity: widget.opacity,
              ),
              size: const Size(300, 400),
            ),
          ),
        );
      },
    );
  }
}

/// Painter pour dessiner le robot en 3D
class RobotPainter extends CustomPainter {
  final double floatingValue;
  final double eyeBlinkValue;
  final double headTiltValue;
  final double opacity;

  RobotPainter({
    required this.floatingValue,
    required this.eyeBlinkValue,
    required this.headTiltValue,
    required this.opacity,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    
    // Gradient de fond
    final bgPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF6366F1).withOpacity(0.1 * opacity),
          const Color(0xFF8B5CF6).withOpacity(0.05 * opacity),
        ],
      ).createShader(
        Rect.fromCircle(center: center, radius: size.width),
      );

    // Dessiner le robot
    _drawRobot(canvas, size, center);
  }

  void _drawRobot(Canvas canvas, Size size, Offset center) {
    final scale = size.width / 300;

    // Sauvegarder le canvas state
    canvas.save();
    canvas.translate(center.dx, center.dy);

    // Antennes
    _drawAntennae(canvas, scale);

    // Corps principal avec détails
    _drawBody(canvas, scale);

    // Panneau de contrôle
    _drawControlPanel(canvas, scale);

    // Tête
    _drawHead(canvas, scale);

    // Écran facial
    _drawFacialDisplay(canvas, scale);

    // Yeux avec plus de détails
    _drawEyes(canvas, scale);

    // Bouche bée avec détails
    _drawMouth(canvas, scale);

    // Bras articulés
    _drawArms(canvas, scale);

    // Pieds/base
    _drawFeet(canvas, scale);

    // Effets de lueur avancés
    _drawAdvancedGlow(canvas, scale);

    // Circuits et LED
    _drawCircuits(canvas, scale);

    canvas.restore();
  }

  void _drawAntennae(Canvas canvas, double scale) {
    final antennaPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          const Color(0xFF10B981),
          const Color(0xFF06B6D4),
        ],
      ).createShader(
        Rect.fromLTWH(-30 * scale, -130 * scale, 60 * scale, 60 * scale),
      )
      ..strokeWidth = 3 * scale
      ..strokeCap = StrokeCap.round;

    // Antenne gauche
    canvas.drawLine(
      Offset(-15 * scale, -100 * scale),
      Offset(-25 * scale, -130 * scale),
      antennaPaint,
    );

    // Antenne droite
    canvas.drawLine(
      Offset(15 * scale, -100 * scale),
      Offset(25 * scale, -130 * scale),
      antennaPaint,
    );

    // Sphères aux extrémités
    final spherePaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF06B6D4),
          const Color(0xFF10B981),
        ],
      ).createShader(
        Rect.fromCircle(center: Offset(-25 * scale, -130 * scale), radius: 4 * scale),
      );

    canvas.drawCircle(Offset(-25 * scale, -130 * scale), 4 * scale, spherePaint);
    canvas.drawCircle(Offset(25 * scale, -130 * scale), 4 * scale, spherePaint);
  }

  void _drawBody(Canvas canvas, double scale) {
    // Couche arrière (ombre 3D)
    final backLayerPaint = Paint()
      ..color = const Color(0xFF4F46E5).withOpacity(opacity * 0.5);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-42 * scale, -18 * scale, 84 * scale, 104 * scale),
        Radius.circular(15 * scale),
      ),
      backLayerPaint,
    );

    // Corps principal - gradient bleu/indigo
    final bodyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          const Color(0xFF6366F1).withOpacity(opacity),
          const Color(0xFF4F46E5).withOpacity(opacity),
        ],
      ).createShader(
        Rect.fromLTWH(-40 * scale, -20 * scale, 80 * scale, 100 * scale),
      );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-40 * scale, -20 * scale, 80 * scale, 100 * scale),
        Radius.circular(15 * scale),
      ),
      bodyPaint,
    );

    // Bordure brillante
    final borderPaint = Paint()
      ..color = const Color(0xFF10B981).withOpacity(0.3 * opacity)
      ..strokeWidth = 2 * scale
      ..style = PaintingStyle.stroke;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-40 * scale, -20 * scale, 80 * scale, 100 * scale),
        Radius.circular(15 * scale),
      ),
      borderPaint,
    );

    // Panneaux technologiques (3)
    for (int i = 0; i < 3; i++) {
      // Panel background
      final panelBackPaint = Paint()
        ..color = const Color(0xFF4F46E5).withOpacity(0.4 * opacity);

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            -32 * scale,
            -8 * scale + (i * 28 * scale),
            64 * scale,
            20 * scale,
          ),
          Radius.circular(8 * scale),
        ),
        panelBackPaint,
      );

      // Panel with gradient
      final panelPaint = Paint()
        ..shader = LinearGradient(
          colors: [
            const Color(0xFF10B981).withOpacity(0.3 * opacity),
            const Color(0xFF06B6D4).withOpacity(0.2 * opacity),
          ],
        ).createShader(
          Rect.fromLTWH(
            -32 * scale,
            -8 * scale + (i * 28 * scale),
            64 * scale,
            20 * scale,
          ),
        );

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            -32 * scale,
            -8 * scale + (i * 28 * scale),
            64 * scale,
            20 * scale,
          ),
          Radius.circular(8 * scale),
        ),
        panelPaint,
      );

      // Petites LED sur les panneaux
      for (int j = 0; j < 3; j++) {
        final ledPaint = Paint()
          ..color = const Color(0xFF10B981).withOpacity(0.6 * opacity);
        canvas.drawCircle(
          Offset(
            -26 * scale + (j * 20 * scale),
            -2 * scale + (i * 28 * scale),
          ),
          1.5 * scale,
          ledPaint,
        );
      }
    }

    // Bande réfléchissante au milieu
    final reflectionPaint = Paint()
      ..color = Colors.white.withOpacity(0.1 * opacity);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-35 * scale, 20 * scale, 70 * scale, 3 * scale),
        Radius.circular(2 * scale),
      ),
      reflectionPaint,
    );
  }

  void _drawControlPanel(Canvas canvas, double scale) {
    // Panneau de contrôle central
    final panelPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          const Color(0xFF8B5CF6).withOpacity(0.4 * opacity),
          const Color(0xFF6366F1).withOpacity(0.3 * opacity),
        ],
      ).createShader(
        Rect.fromLTWH(-28 * scale, 35 * scale, 56 * scale, 25 * scale),
      );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-28 * scale, 35 * scale, 56 * scale, 25 * scale),
        Radius.circular(6 * scale),
      ),
      panelPaint,
    );

    // Boutons de contrôle (petits carrés)
    final buttonPaint = Paint()
      ..color = const Color(0xFF10B981).withOpacity(0.5 * opacity);

    for (int i = 0; i < 4; i++) {
      canvas.drawRect(
        Rect.fromLTWH(
          -24 * scale + (i * 12 * scale),
          40 * scale,
          8 * scale,
          8 * scale,
        ),
        buttonPaint,
      );
    }

    // Indicateur LED central
    final ledPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFEF4444).withOpacity(0.8 * opacity),
          const Color(0xFFDC2626).withOpacity(0.4 * opacity),
        ],
      ).createShader(
        Rect.fromCircle(center: Offset(0, 50 * scale), radius: 3 * scale),
      );

    canvas.drawCircle(Offset(0, 50 * scale), 3 * scale, ledPaint);
  }

  void _drawHead(Canvas canvas, double scale) {
    // Arrière-plan ombre 3D
    final shadowPaint = Paint()
      ..color = const Color(0xFF4F46E5).withOpacity(opacity * 0.5);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-52 * scale, -98 * scale, 104 * scale, 92 * scale),
        Radius.circular(20 * scale),
      ),
      shadowPaint,
    );

    // Tête - carré arrondi avec dégradé avancé
    final headPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          const Color(0xFF8B5CF6).withOpacity(opacity * 0.95),
          const Color(0xFF6366F1).withOpacity(opacity * 0.85),
          const Color(0xFF4F46E5).withOpacity(opacity * 0.8),
        ],
      ).createShader(
        Rect.fromLTWH(-50 * scale, -100 * scale, 100 * scale, 90 * scale),
      );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-50 * scale, -100 * scale, 100 * scale, 90 * scale),
        Radius.circular(20 * scale),
      ),
      headPaint,
    );

    // Détails technologiques supérieurs (ligne de LED)
    for (int i = 0; i < 5; i++) {
      final ledPaint = Paint()
        ..color = const Color(0xFF10B981).withOpacity(0.5 * opacity);
      canvas.drawCircle(
        Offset(-40 * scale + (i * 20 * scale), -95 * scale),
        1.5 * scale,
        ledPaint,
      );
    }

    // Cristal central supérieur
    final crystalPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          const Color(0xFF10B981).withOpacity(0.4 * opacity),
          const Color(0xFF06B6D4).withOpacity(0.3 * opacity),
        ],
      ).createShader(
        Rect.fromLTWH(-10 * scale, -95 * scale, 20 * scale, 15 * scale),
      );

    canvas.drawRect(
      Rect.fromLTWH(-10 * scale, -95 * scale, 20 * scale, 15 * scale),
      crystalPaint,
    );

    // Border principal
    final borderPaint = Paint()
      ..color = const Color(0xFF10B981).withOpacity(0.4 * opacity)
      ..strokeWidth = 2 * scale
      ..style = PaintingStyle.stroke;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-50 * scale, -100 * scale, 100 * scale, 90 * scale),
        Radius.circular(20 * scale),
      ),
      borderPaint,
    );

    // Glow externe
    final glowPaint = Paint()
      ..color = const Color(0xFF06B6D4).withOpacity(0.2 * opacity)
      ..strokeWidth = 3 * scale
      ..style = PaintingStyle.stroke;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-52 * scale, -102 * scale, 104 * scale, 94 * scale),
        Radius.circular(22 * scale),
      ),
      glowPaint,
    );
  }

  void _drawFacialDisplay(Canvas canvas, double scale) {
    // Écran facial - grille d'affichage
    final displayBackPaint = Paint()
      ..color = const Color(0xFF1F2937).withOpacity(0.7 * opacity);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-35 * scale, -75 * scale, 70 * scale, 30 * scale),
        Radius.circular(5 * scale),
      ),
      displayBackPaint,
    );

    // Border écran avec lueur
    final displayBorderPaint = Paint()
      ..color = const Color(0xFF10B981).withOpacity(0.6 * opacity)
      ..strokeWidth = 1.5 * scale
      ..style = PaintingStyle.stroke;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-35 * scale, -75 * scale, 70 * scale, 30 * scale),
        Radius.circular(5 * scale),
      ),
      displayBorderPaint,
    );

    // Pixels d'affichage animés
    final pixelCount = 8;
    final pixelSize = 5 * scale;
    final spacing = 8 * scale;

    for (int row = 0; row < 3; row++) {
      for (int col = 0; col < pixelCount; col++) {
        // Animation du scintillement des pixels
        final pixelActive = (floatingValue * 10 + row + col).floor() % 3 == 0;
        
        final pixelPaint = Paint()
          ..color = pixelActive
              ? const Color(0xFF10B981).withOpacity(0.8 * opacity)
              : const Color(0xFF10B981).withOpacity(0.2 * opacity);

        final pixelX = -32 * scale + (col * spacing);
        final pixelY = -70 * scale + (row * spacing);

        canvas.drawRect(
          Rect.fromLTWH(pixelX, pixelY, pixelSize, pixelSize),
          pixelPaint,
        );
      }
    }

    // Glow interne de l'écran
    final screenGlowPaint = Paint()
      ..color = const Color(0xFF10B981).withOpacity(0.15 * opacity)
      ..strokeWidth = 2 * scale
      ..style = PaintingStyle.stroke;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-33 * scale, -73 * scale, 66 * scale, 28 * scale),
        Radius.circular(4 * scale),
      ),
      screenGlowPaint,
    );
  }

  void _drawEyes(Canvas canvas, double scale) {
    final eyeDistance = 20 * scale;
    final eyeRadius = 8 * scale;

    // Clignotement
    double eyeOpenness = 1.0;
    if (eyeBlinkValue > 0.45 && eyeBlinkValue < 0.55) {
      eyeOpenness = 1.0 - ((eyeBlinkValue - 0.45) / 0.1);
    }

    // Oeil gauche
    _drawEye(canvas, Offset(-eyeDistance, -65 * scale), scale, eyeOpenness);

    // Oeil droit
    _drawEye(canvas, Offset(eyeDistance, -65 * scale), scale, eyeOpenness);
  }

  void _drawEye(Canvas canvas, Offset position, double scale, double openness) {
    // Blanc de l'oeil
    final whitePaint = Paint()
      ..color = Colors.white.withOpacity(0.9 * opacity);

    canvas.drawCircle(position, 8 * scale, whitePaint);

    // Pupille avec gradient
    final pupilPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF6366F1),
          const Color(0xFF4F46E5),
        ],
      ).createShader(
        Rect.fromCircle(center: position, radius: 5 * scale),
      );

    // Appliquer l'effet de clignotement
    canvas.drawCircle(
      position,
      5 * scale * openness,
      pupilPaint,
    );

    // Reflet lumineux
    final shinePaint = Paint()
      ..color = Colors.white.withOpacity(0.6 * openness * opacity);

    canvas.drawCircle(
      position + Offset(2 * scale, -2 * scale),
      2 * scale,
      shinePaint,
    );
  }

  void _drawMouth(Canvas canvas, double scale) {
    final mouthPaint = Paint()
      ..color = const Color(0xFF10B981).withOpacity(0.7 * opacity)
      ..strokeWidth = 3 * scale
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Bouche bée (O)
    final mouthCenter = Offset(0, -35 * scale);
    final mouthWidth = 12 * scale;
    final mouthHeight = 18 * scale;

    // Dessiner la bouche bée comme une ellipse/cercle ouvert
    canvas.drawArc(
      Rect.fromCenter(
        center: mouthCenter,
        width: mouthWidth * 2,
        height: mouthHeight * 2,
      ),
      0,
      math.pi * 1.8,
      false,
      mouthPaint,
    );

    // Intérieur de la bouche avec gradient violet
    final mouthFill = Paint()
      ..color = const Color(0xFF8B5CF6).withOpacity(0.3 * opacity);

    canvas.drawArc(
      Rect.fromCenter(
        center: mouthCenter,
        width: mouthWidth * 2,
        height: mouthHeight * 2,
      ),
      0.2,
      math.pi * 1.4,
      true,
      mouthFill,
    );
  }

  void _drawArms(Canvas canvas, double scale) {
    final armPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          const Color(0xFF10B981).withOpacity(opacity),
          const Color(0xFF06B6D4).withOpacity(opacity),
        ],
      ).createShader(
        Rect.fromLTWH(-70 * scale, -10 * scale, 140 * scale, 30 * scale),
      )
      ..strokeWidth = 10 * scale
      ..strokeCap = StrokeCap.round;

    // Bras gauche
    canvas.drawLine(
      Offset(-40 * scale, 0),
      Offset(-70 * scale, 20 * scale),
      armPaint,
    );

    // Bras droit
    canvas.drawLine(
      Offset(40 * scale, 0),
      Offset(70 * scale, 20 * scale),
      armPaint,
    );

    // Mains (cercles)
    final handPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF06B6D4),
          const Color(0xFF10B981),
        ],
      ).createShader(
        Rect.fromCircle(center: Offset(-70 * scale, 20 * scale), radius: 8 * scale),
      );

    canvas.drawCircle(Offset(-70 * scale, 20 * scale), 8 * scale, handPaint);
    canvas.drawCircle(Offset(70 * scale, 20 * scale), 8 * scale, handPaint);
  }

  void _drawFeet(Canvas canvas, double scale) {
    // Pieds/base du robot
    const footYStart = 60.0;
    const footWidth = 28.0;
    const footHeight = 15.0;

    for (int i = 0; i < 2; i++) {
      final xOffset = i == 0 ? -25.0 : 25.0;

      // Ombre du pied
      final shadowPaint = Paint()
        ..color = const Color(0xFF4F46E5).withOpacity(0.4 * opacity);

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            (xOffset - footWidth / 2) * scale,
            (footYStart + 2) * scale,
            footWidth * scale,
            footHeight * scale,
          ),
          Radius.circular(4 * scale),
        ),
        shadowPaint,
      );

      // Pied principal avec gradient
      final footPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF10B981).withOpacity(0.6 * opacity),
            const Color(0xFF06B6D4).withOpacity(0.5 * opacity),
          ],
        ).createShader(
          Rect.fromLTWH(
            (xOffset - footWidth / 2) * scale,
            footYStart * scale,
            footWidth * scale,
            footHeight * scale,
          ),
        );

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            (xOffset - footWidth / 2) * scale,
            footYStart * scale,
            footWidth * scale,
            footHeight * scale,
          ),
          Radius.circular(4 * scale),
        ),
        footPaint,
      );

      // Connecteurs LED sur les pieds
      for (int j = 0; j < 3; j++) {
        final ledPaint = Paint()
          ..color = const Color(0xFFEF4444).withOpacity(0.6 * opacity);

        canvas.drawCircle(
          Offset(
            (xOffset - 8 + j * 8) * scale,
            (footYStart + footHeight / 2) * scale,
          ),
          1.2 * scale,
          ledPaint,
        );
      }
    }
  }

  void _drawAdvancedGlow(Canvas canvas, double scale) {
    // Glow externe multiple couches
    final glowLayers = [
      {'radius': 180.0, 'colors': [0xFF10B981, 0xFF06B6D4], 'opacity': 0.15},
      {'radius': 130.0, 'colors': [0xFF06B6D4, 0xFF10B981], 'opacity': 0.2},
      {'radius': 100.0, 'colors': [0xFF8B5CF6, 0xFF6366F1], 'opacity': 0.1},
    ];

    for (final layer in glowLayers) {
      final radius = (layer['radius'] as num).toDouble() * scale;
      final colors = layer['colors'] as List<int>;
      final layerOpacity = (layer['opacity'] as num).toDouble();

      final glowPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            Color(colors[0]).withOpacity(layerOpacity * opacity),
            Color(colors[1]).withOpacity(layerOpacity * opacity * 0.5),
            Colors.transparent,
          ],
        ).createShader(
          Rect.fromCircle(center: Offset.zero, radius: radius),
        );

      canvas.drawCircle(Offset.zero, radius, glowPaint);
    }

    // Points brillants orbitaux
    final particlePaint = Paint()
      ..color = const Color(0xFF10B981).withOpacity(0.5 * opacity);

    for (int i = 0; i < 8; i++) {
      final angle = (floatingValue * math.pi * 2 + (i * math.pi * 2 / 8));
      final x = math.cos(angle) * 120 * scale;
      final y = math.sin(angle) * 120 * scale;
      
      canvas.drawCircle(Offset(x, y), 2.5 * scale, particlePaint);
    }
  }

  void _drawCircuits(Canvas canvas, double scale) {
    // Circuits et LED distribués
    final circuitPaint = Paint()
      ..color = const Color(0xFF10B981).withOpacity(0.4 * opacity)
      ..strokeWidth = 1 * scale
      ..style = PaintingStyle.stroke;

    // Lignes de circuit horizontales
    for (int i = 0; i < 4; i++) {
      final yPos = (-60 + i * 30) * scale;
      canvas.drawLine(
        Offset(-45 * scale, yPos),
        Offset(45 * scale, yPos),
        circuitPaint,
      );
    }

    // Lignes de circuit verticales
    for (int i = 0; i < 5; i++) {
      final xPos = (-40 + i * 20) * scale;
      canvas.drawLine(
        Offset(xPos, -80 * scale),
        Offset(xPos, 50 * scale),
        circuitPaint,
      );
    }

    // Nœuds de connexion (LED points)
    final ledPaint = Paint();

    for (int x = -2; x <= 2; x++) {
      for (int y = -2; y <= 1; y++) {
        final isActive = (floatingValue * 15 + x.abs() + y.abs()).floor() % 2 == 0;

        ledPaint
          ..color = isActive
              ? const Color(0xFF10B981).withOpacity(0.7 * opacity)
              : const Color(0xFF10B981).withOpacity(0.2 * opacity);

        canvas.drawCircle(
          Offset(x * 20 * scale, (-60 + y * 30) * scale),
          1.8 * scale,
          ledPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(RobotPainter oldDelegate) {
    return oldDelegate.floatingValue != floatingValue ||
        oldDelegate.eyeBlinkValue != eyeBlinkValue ||
        oldDelegate.headTiltValue != headTiltValue;
  }
}
