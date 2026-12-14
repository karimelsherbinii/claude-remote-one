import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_sizes.dart';

/// Rounded-square icon button for screen headers (settings, new chat).
class DefaultSquareIconButton extends StatelessWidget {
  final IconData icon;
  final String semanticLabel;
  final VoidCallback? onPressed;

  const DefaultSquareIconButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      tooltip: semanticLabel,
      iconSize: AppSizes.iconMedium,
      style: IconButton.styleFrom(
        fixedSize: Size.square(AppSizes.minimumTouchTarget),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textSecondary,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.iconButton,
          side: const BorderSide(
            color: AppColors.outline,
            width: AppSizes.hairline,
          ),
        ),
      ),
      icon: Icon(icon),
    );
  }
}
