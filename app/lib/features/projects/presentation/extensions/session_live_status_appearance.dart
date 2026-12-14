import 'package:flutter/material.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/session_live_status.dart';

/// How each live status looks on screen: teal working, amber waiting on
/// The owner, gray stopped.
extension SessionLiveStatusAppearance on SessionLiveStatus {
  Color get dotColor => switch (this) {
    SessionLiveStatus.busy || SessionLiveStatus.idle => AppColors.accent,
    SessionLiveStatus.waiting => AppColors.attention,
    SessionLiveStatus.offline => AppColors.stopped,
  };

  Color get labelColor =>
      this == SessionLiveStatus.offline ? AppColors.textSecondary : dotColor;

  String get label => switch (this) {
    SessionLiveStatus.busy => AppStrings.statusWorking,
    SessionLiveStatus.idle => AppStrings.statusOpen,
    SessionLiveStatus.waiting => AppStrings.statusWaiting,
    SessionLiveStatus.offline => AppStrings.statusStopped,
  };
}
