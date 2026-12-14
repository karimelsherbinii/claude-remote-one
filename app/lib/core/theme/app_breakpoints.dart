import 'package:flutter/widgets.dart';

/// Named layout classes shared by every screen.
enum AppLayoutClass {
  phone(designSize: Size(390, 844)),
  tablet(designSize: Size(834, 1194)),
  desktop(designSize: Size(1280, 800));

  final Size designSize;

  const AppLayoutClass({required this.designSize});

  static const double tabletMinimumWidth = 600;
  static const double desktopMinimumWidth = 1024;

  static AppLayoutClass fromWidth(double width) {
    if (width >= desktopMinimumWidth) return AppLayoutClass.desktop;
    if (width >= tabletMinimumWidth) return AppLayoutClass.tablet;
    return AppLayoutClass.phone;
  }

  bool get usesNavigationRail => this != AppLayoutClass.phone;

  /// Phones scale sizes from the 390×844 design frame. Tablets and the Mac
  /// lay out at real size (1 design point = 1 point) and use the extra room
  /// for the sidebar and side panels instead of growing everything.
  bool get scalesWithScreen => this == AppLayoutClass.phone;

  Size designSizeFor(Size screenSize) =>
      scalesWithScreen ? designSize : screenSize;
}
