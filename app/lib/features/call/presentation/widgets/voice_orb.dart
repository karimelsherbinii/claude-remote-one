import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../domain/entities/call_phase.dart';
import '../../../../core/theme/app_sizes.dart';
import 'voice_orb_painter.dart';

/// The animated orb of the voice call. Owns only its frame clock.
class VoiceOrb extends StatefulWidget {
  final CallPhase phase;
  final double soundLevel;
  final String semanticLabel;
  final VoidCallback? onTap;

  /// Defaults to the call orb size; the Mac sidebar shows a small one.
  final double? diameter;

  const VoiceOrb({
    super.key,
    required this.phase,
    required this.soundLevel,
    required this.semanticLabel,
    required this.onTap,
    this.diameter,
  });

  @override
  State<VoiceOrb> createState() => _VoiceOrbState();
}

class _VoiceOrbState extends State<VoiceOrb>
    with SingleTickerProviderStateMixin {
  final ValueNotifier<double> _elapsedSeconds = ValueNotifier(0);
  late final Ticker _ticker = createTicker(
    (elapsed) => _elapsedSeconds.value =
        elapsed.inMicroseconds / Duration.microsecondsPerSecond,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Respect the system "reduce motion" setting: draw one still frame.
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion && _ticker.isActive) _ticker.stop();
    if (!reduceMotion && !_ticker.isActive) _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _elapsedSeconds.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: widget.onTap != null,
      label: widget.semanticLabel,
      child: GestureDetector(
        onTap: widget.onTap,
        behavior: HitTestBehavior.opaque,
        child: RepaintBoundary(
          child: CustomPaint(
            size: Size.square(
              (widget.diameter ?? AppSizes.callOrb) *
                  VoiceOrbPainter.frameRatio,
            ),
            painter: VoiceOrbPainter(
              elapsedSeconds: _elapsedSeconds,
              phase: widget.phase,
              soundLevel: widget.soundLevel,
            ),
          ),
        ),
      ),
    );
  }
}
