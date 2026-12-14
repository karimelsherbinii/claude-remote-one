import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_sizes.dart';
import '../../../../core/theme/app_spacing.dart';

/// Seven teal bars that rise with the loudness of the owner's voice.
class VoiceLevelBars extends StatelessWidget {
  /// Each bar's share of the full height, and its opacity, at full voice.
  static const List<(double, double)> _bars = [
    (0.29, 0.5),
    (0.57, 0.7),
    (0.93, 1),
    (0.71, 0.85),
    (0.43, 0.6),
    (0.79, 0.9),
    (0.36, 0.55),
  ];
  static const double _quietShare = 0.25;
  static const Duration _smoothing = Duration(milliseconds: 140);

  final double soundLevel;

  const VoiceLevelBars({super.key, required this.soundLevel});

  @override
  Widget build(BuildContext context) {
    final maximumHeight = AppSizes.voiceLevelBarMaximumHeight;
    final level = soundLevel.clamp(0.0, 1.0);
    return ExcludeSemantics(
      child: SizedBox(
        height: maximumHeight,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.extraSmall + 1,
          children: [
            for (final (share, opacity) in _bars)
              AnimatedContainer(
                duration: _smoothing,
                width: AppSizes.voiceLevelBarWidth,
                height:
                    maximumHeight *
                    share *
                    (_quietShare + (1 - _quietShare) * level),
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: opacity),
                  borderRadius: BorderRadius.circular(
                    AppSizes.voiceLevelBarWidth / 2,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
