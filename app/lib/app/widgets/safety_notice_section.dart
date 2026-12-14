import 'package:flutter/material.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/default_section_label.dart';
import '../../core/widgets/default_surface_card.dart';
import '../../core/theme/app_icons.dart';

/// "الأمان": what the manager can and cannot do on the laptop.
class SafetyNoticeSection extends StatelessWidget {
  const SafetyNoticeSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.medium - AppSpacing.hairline,
      children: [
        const DefaultSectionLabel(text: AppStrings.safetySection),
        DefaultSurfaceCard(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.medium,
            children: [
              const Icon(AppIcons.safety, color: AppColors.attention),
              Expanded(
                child: Text(
                  AppStrings.safetyNotice,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
