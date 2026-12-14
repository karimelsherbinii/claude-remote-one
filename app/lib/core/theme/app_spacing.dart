import 'package:flutter_screenutil/flutter_screenutil.dart';

/// The one spacing scale. Gaps between and inside sections both come from here.
abstract final class AppSpacing {
  static double get hairline => 2.r;
  static double get extraSmall => 4.r;
  static double get compact => 6.r;
  static double get small => 8.r;
  static double get medium => 12.r;
  static double get large => 16.r;
  static double get extraLarge => 24.r;
  static double get callControlsGap => 28.r;
  static double get section => 32.r;
  static double get screenEdge => 20.r;

  /// Space above a screen title, below the status bar.
  static double get headerTop => 12.r;
}
