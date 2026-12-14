import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/call_phase.dart';

/// Motion and color of the orb in each phase.
extension CallPhaseAppearance on CallPhase {
  /// Seconds for the inner colors to make one full turn.
  double get rotationSeconds => switch (this) {
    CallPhase.idle => 16,
    CallPhase.listening => 7,
    CallPhase.thinking => 2.4,
    CallPhase.speaking => 5,
  };

  /// Seconds for one breath (grow and shrink back).
  double get breathingSeconds => switch (this) {
    CallPhase.idle => 6,
    CallPhase.listening => 2.2,
    CallPhase.thinking => 3.4,
    CallPhase.speaking => 0.62,
  };

  /// How much larger the orb gets at the top of a breath.
  double get breathingScale => switch (this) {
    CallPhase.idle => 1.02,
    CallPhase.listening => 1.09,
    CallPhase.thinking => 1.03,
    CallPhase.speaking => 1.14,
  };

  double get brightness => this == CallPhase.idle ? 0.6 : 1;

  /// Thinking turns cooler; every other phase uses the full palette.
  List<Color> get blobColors => this == CallPhase.thinking
      ? const [AppColors.orbViolet, AppColors.orbTeal, AppColors.orbBlue]
      : const [AppColors.orbCoral, AppColors.orbViolet, AppColors.orbTeal];
}
