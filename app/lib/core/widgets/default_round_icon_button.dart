import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';

enum DefaultRoundIconButtonVariant {
  /// Raised surface with a hairline border.
  neutral(
    background: AppColors.surfaceRaised,
    foreground: AppColors.textPrimary,
    border: AppColors.outline,
  ),

  /// Like [neutral], with a teal icon (the microphone in the composer).
  neutralWithAccentIcon(
    background: AppColors.surfaceRaised,
    foreground: AppColors.accent,
    border: AppColors.outline,
  ),

  /// Solid teal (send).
  accent(background: AppColors.accent, foreground: AppColors.onAccent),

  /// Solid red with a soft shadow (end call).
  danger(
    background: AppColors.danger,
    foreground: AppColors.onDanger,
    castsShadow: true,
  );

  final Color background;
  final Color foreground;
  final Color? border;
  final bool castsShadow;

  const DefaultRoundIconButtonVariant({
    required this.background,
    required this.foreground,
    this.border,
    this.castsShadow = false,
  });
}

/// Circular icon-only button. Always carries a spoken label for accessibility.
class DefaultRoundIconButton extends StatelessWidget {
  final IconData icon;
  final String semanticLabel;
  final VoidCallback? onPressed;
  final DefaultRoundIconButtonVariant variant;
  final double? diameter;

  const DefaultRoundIconButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.variant = DefaultRoundIconButtonVariant.neutral,
    this.diameter,
  });

  @override
  Widget build(BuildContext context) {
    final size = diameter ?? AppSizes.minimumTouchTarget;
    final border = variant.border;
    final button = IconButton(
      onPressed: onPressed,
      tooltip: semanticLabel,
      iconSize: size * 0.4,
      style: IconButton.styleFrom(
        fixedSize: Size.square(size),
        backgroundColor: variant.background,
        foregroundColor: variant.foreground,
        disabledBackgroundColor: variant.background.withValues(alpha: 0.4),
        disabledForegroundColor: variant.foreground.withValues(alpha: 0.4),
        shape: CircleBorder(
          side: border == null
              ? BorderSide.none
              : BorderSide(color: border, width: AppSizes.hairline),
        ),
      ),
      icon: Icon(icon),
    );
    if (!variant.castsShadow) return button;
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: variant.background.withValues(alpha: 0.35),
            blurRadius: size * 0.32,
            offset: Offset(0, size * 0.1),
          ),
        ],
      ),
      child: button,
    );
  }
}
