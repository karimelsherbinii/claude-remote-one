import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_sizes.dart';
import '../theme/app_spacing.dart';

/// How a card reads: plain, or amber for something waiting on the owner.
enum DefaultSurfaceTone {
  neutral(fillAlpha: 1, borderAlpha: 1),
  attention(fillAlpha: 0.08, borderAlpha: 0.28),

  /// The item picked in a list or grid (Mac projects).
  selected(fillAlpha: 1, borderAlpha: 1);

  final double fillAlpha;
  final double borderAlpha;

  const DefaultSurfaceTone({
    required this.fillAlpha,
    required this.borderAlpha,
  });

  Color get fill => switch (this) {
    neutral => AppColors.surface,
    attention => AppColors.attention.withValues(alpha: fillAlpha),
    selected => AppColors.surfaceRaised,
  };

  Color get border => switch (this) {
    neutral => AppColors.outline,
    attention => AppColors.attention.withValues(alpha: borderAlpha),
    selected => AppColors.accent,
  };
}

/// The one card of the app: dark surface, hairline border, rounded corners.
/// Tappable when [onTap] is given.
class DefaultSurfaceCard extends StatelessWidget {
  final Widget child;
  final DefaultSurfaceTone tone;
  final EdgeInsetsGeometry? padding;
  final BorderRadius? borderRadius;
  final VoidCallback? onTap;

  const DefaultSurfaceCard({
    super.key,
    required this.child,
    this.tone = DefaultSurfaceTone.neutral,
    this.padding,
    this.borderRadius,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? AppRadius.card;
    final content = Padding(
      padding: padding ?? EdgeInsets.all(AppSpacing.large),
      child: child,
    );
    return Material(
      color: tone.fill,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: tone.border, width: AppSizes.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap == null ? content : InkWell(onTap: onTap, child: content),
    );
  }
}
