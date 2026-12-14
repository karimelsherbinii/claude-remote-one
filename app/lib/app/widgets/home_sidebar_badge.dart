import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';

/// Amber count next to "المشاريع": how many sessions wait on the owner.
class HomeSidebarBadge extends StatelessWidget {
  final int count;

  const HomeSidebarBadge({super.key, required this.count});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.attention.withValues(alpha: 0.16),
        borderRadius: AppRadius.pill,
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.compact,
          vertical: AppSpacing.hairline,
        ),
        child: Text(
          '$count',
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: AppColors.attention,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
