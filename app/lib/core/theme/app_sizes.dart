import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Fixed component sizes from the design system.
abstract final class AppSizes {
  static double get minimumTouchTarget => 44.r;
  static double get composerControl => 48.r;
  static double get callControl => 64.r;
  static double get endCallControl => 76.r;
  static double get statusDot => 8.r;
  static double get smallStatusDot => 7.r;
  static double get stepIndicator => 24.r;
  static double get attentionBadge => 36.r;
  static double get iconExtraSmall => 14.r;
  static double get iconSmall => 18.r;
  static double get iconMedium => 22.r;
  static double get iconLarge => 26.r;
  static double get fieldHeight => 46.r;
  static double get navigationItemHeight => 52.r;
  static double get maximumContentWidth => 760.r;

  /// Diameter of the orb on the home screen and in the call.
  static double get callOrb => 236.r;

  /// Mac and tablet: the navigation sidebar and the side panel.
  static double get sidebarWidth => 232.r;
  static double get compactSidebarWidth => 200.r;
  static double get sidePanelWidth => 340.r;
  static double get callSidePanelWidth => 360.r;
  static double get sidebarOrb => 26.r;
  static double get sidebarItemHeight => 44.r;
  static double get projectTileHeight => 104.r;
  static double get projectTileMinimumWidth => 240.r;
  static double get searchFieldWidth => 260.r;
  static double get searchFieldHeight => 40.r;

  static double get voiceLevelBarWidth => 4.r;
  static double get voiceLevelBarMaximumHeight => 28.r;

  static const double hairline = 1;
}
