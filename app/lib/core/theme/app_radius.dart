import 'package:flutter/widgets.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

abstract final class AppRadius {
  /// Fields and buttons inside cards.
  static BorderRadius get control => BorderRadius.circular(12.r);

  /// Square icon buttons in screen headers.
  static BorderRadius get iconButton => BorderRadius.circular(14.r);

  /// Small tiles such as the stat tiles.
  static BorderRadius get tile => BorderRadius.circular(16.r);

  /// Cards and list rows.
  static BorderRadius get card => BorderRadius.circular(18.r);

  static Radius get bubbleCorner => Radius.circular(18.r);
  static Radius get bubbleTail => Radius.circular(6.r);

  static BorderRadius get pill => BorderRadius.circular(999);
}
