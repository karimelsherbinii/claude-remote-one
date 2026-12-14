import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/call_phase.dart';
import '../extensions/call_phase_appearance.dart';

/// Paints the orb: a soft glow, a slowly morphing body, three colored lights
/// turning inside it, and a highlight. Repaints from [elapsedSeconds].
class VoiceOrbPainter extends CustomPainter {
  /// The canvas is this many times the orb diameter, to fit the glow.
  static const double frameRatio = 1.45;

  static const int _outlinePointCount = 72;

  /// How much larger the orb gets at full voice loudness.
  static const double _loudnessGrowth = 0.12;

  final ValueNotifier<double> elapsedSeconds;
  final CallPhase phase;
  final double soundLevel;

  VoiceOrbPainter({
    required this.elapsedSeconds,
    required this.phase,
    required this.soundLevel,
  }) : super(repaint: elapsedSeconds);

  @override
  void paint(Canvas canvas, Size size) {
    final seconds = elapsedSeconds.value;
    final center = size.center(Offset.zero);
    final restingRadius =
        size.shortestSide / 2 / frameRatio / (1 + _loudnessGrowth);
    final breath =
        0.5 - 0.5 * math.cos(2 * math.pi * seconds / phase.breathingSeconds);
    final radius =
        restingRadius *
        (1 +
            (phase.breathingScale - 1) * breath +
            _loudnessGrowth * soundLevel);

    _paintGlow(canvas, center, radius, breath);
    final body = _bodyPath(center, radius, seconds);
    canvas.save();
    canvas.clipPath(body);
    canvas.drawPath(body, Paint()..color = AppColors.orbCore);
    _paintLights(canvas, center, radius, seconds);
    _paintHighlight(canvas, center, radius);
    canvas.restore();
  }

  void _paintGlow(Canvas canvas, Offset center, double radius, double breath) {
    final strength = phase.brightness * (0.55 + 0.35 * breath);
    final glowRadius = radius * frameRatio;
    final paint = Paint()
      ..shader = ui.Gradient.radial(
        center,
        glowRadius,
        [
          AppColors.orbCoral.withValues(alpha: 0.42 * strength),
          AppColors.orbViolet.withValues(alpha: 0.28 * strength),
          AppColors.background.withValues(alpha: 0),
        ],
        [0, 0.55, 1],
      )
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, radius * 0.12);
    canvas.drawCircle(center, glowRadius, paint);
  }

  /// A circle whose edge drifts in and out, so the orb never looks rigid.
  Path _bodyPath(Offset center, double radius, double seconds) {
    final path = Path();
    for (var index = 0; index <= _outlinePointCount; index++) {
      final angle = 2 * math.pi * index / _outlinePointCount;
      final wobble =
          1 +
          0.022 * math.sin(3 * angle + seconds * 0.7) +
          0.014 * math.sin(5 * angle - seconds * 0.9);
      final point =
          center + Offset(math.cos(angle), math.sin(angle)) * radius * wobble;
      index == 0
          ? path.moveTo(point.dx, point.dy)
          : path.lineTo(point.dx, point.dy);
    }
    return path..close();
  }

  void _paintLights(
    Canvas canvas,
    Offset center,
    double radius,
    double seconds,
  ) {
    final turn = 2 * math.pi * seconds / phase.rotationSeconds;
    final colors = phase.blobColors;
    for (var index = 0; index < colors.length; index++) {
      final angle = turn + index * 2 * math.pi / colors.length;
      final distance =
          radius * 0.38 * (1 + 0.25 * math.sin(seconds * 0.5 + index * 1.7));
      final lightCenter =
          center + Offset(math.cos(angle), math.sin(angle)) * distance;
      final lightRadius = radius * 0.78;
      final paint = Paint()
        ..blendMode = BlendMode.screen
        ..shader = ui.Gradient.radial(lightCenter, lightRadius, [
          colors[index].withValues(alpha: phase.brightness),
          colors[index].withValues(alpha: 0),
        ])
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, radius * 0.1);
      canvas.drawCircle(lightCenter, lightRadius, paint);
    }
  }

  void _paintHighlight(Canvas canvas, Offset center, double radius) {
    final highlightCenter = center + Offset(-radius * 0.36, -radius * 0.48);
    final paint = Paint()
      ..shader = ui.Gradient.radial(highlightCenter, radius * 0.7, [
        Colors.white.withValues(alpha: 0.34 * phase.brightness),
        Colors.white.withValues(alpha: 0),
      ]);
    canvas.drawCircle(center, radius * 1.1, paint);
  }

  @override
  bool shouldRepaint(VoiceOrbPainter oldDelegate) =>
      oldDelegate.phase != phase || oldDelegate.soundLevel != soundLevel;
}
