import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/default_surface_card.dart';

/// One number with its label, e.g. "3 · جلسات شغالة".
class ProjectsStatTile extends StatelessWidget {
  final int value;
  final String label;
  final Color valueColor;

  const ProjectsStatTile({
    super.key,
    required this.value,
    required this.label,
    this.valueColor = AppColors.textPrimary,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return DefaultSurfaceCard(
      borderRadius: AppRadius.tile,
      padding: EdgeInsets.all(AppSpacing.medium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.hairline,
        children: [
          Text(
            '$value',
            style: textTheme.titleLarge?.copyWith(
              color: valueColor,
              fontWeight: FontWeight.w700,
              height: 1.3,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.labelMedium?.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}
