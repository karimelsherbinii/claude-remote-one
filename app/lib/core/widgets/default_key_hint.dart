import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_sizes.dart';
import '../theme/app_spacing.dart';

/// A keyboard key and what it does, e.g. "[Space] تقاطعه". Mac only.
class DefaultKeyHint extends StatelessWidget {
  final String keyLabel;
  final String action;

  const DefaultKeyHint({
    super.key,
    required this.keyLabel,
    required this.action,
  });

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelMedium;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.compact,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: AppRadius.control,
            border: Border.all(
              color: AppColors.outlineStrong,
              width: AppSizes.hairline,
            ),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: AppSpacing.small,
              vertical: AppSpacing.hairline,
            ),
            child: Text(
              keyLabel,
              textDirection: TextDirection.ltr,
              style: style?.copyWith(color: AppColors.textPrimary),
            ),
          ),
        ),
        Text(action, style: style?.copyWith(color: AppColors.textFaint)),
      ],
    );
  }
}
