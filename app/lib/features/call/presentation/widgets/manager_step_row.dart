import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_sizes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/default_activity_spinner.dart';
import '../../../../core/theme/app_icons.dart';

/// One step the manager took: a check when done, a spinner while running.
class ManagerStepRow extends StatelessWidget {
  final String description;
  final bool isDone;

  const ManagerStepRow({
    super.key,
    required this.description,
    required this.isDone,
  });

  @override
  Widget build(BuildContext context) {
    final indicatorSize = AppSizes.stepIndicator;
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: AppSizes.composerControl),
      child: Row(
        spacing: AppSpacing.medium,
        children: [
          isDone
              ? Container(
                  width: indicatorSize,
                  height: indicatorSize,
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    AppIcons.done,
                    size: AppSizes.iconExtraSmall,
                    color: AppColors.accent,
                  ),
                )
              : DefaultActivitySpinner(diameter: indicatorSize),
          Expanded(
            child: Text(
              description,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: isDone ? AppColors.textSecondary : AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
