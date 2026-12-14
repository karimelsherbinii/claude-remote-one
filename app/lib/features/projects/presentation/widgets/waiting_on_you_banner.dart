import 'package:flutter/material.dart';

import '../../../../core/widgets/default_content_text.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_sizes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/default_surface_card.dart';
import '../../domain/entities/waiting_session.dart';
import '../../../../core/theme/app_icons.dart';

/// Amber row on the home screen: how many sessions wait on the owner and the
/// newest one. Tapping opens the projects.
class WaitingOnYouBanner extends StatelessWidget {
  final List<WaitingSession> waitingSessions;
  final VoidCallback onTap;

  const WaitingOnYouBanner({
    super.key,
    required this.waitingSessions,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final newest = waitingSessions.first;
    return DefaultSurfaceCard(
      tone: DefaultSurfaceTone.attention,
      onTap: onTap,
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.large,
        vertical: AppSpacing.medium + AppSpacing.hairline,
      ),
      child: Row(
        spacing: AppSpacing.medium,
        children: [
          Container(
            width: AppSizes.attentionBadge,
            height: AppSizes.attentionBadge,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.attention.withValues(alpha: 0.16),
              borderRadius: AppRadius.control,
            ),
            child: Text(
              '${waitingSessions.length}',
              style: textTheme.labelLarge?.copyWith(
                color: AppColors.attention,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.hairline,
              children: [
                Text(
                  AppStrings.waitingOnYouTitle(waitingSessions.length),
                  style: textTheme.labelLarge,
                ),
                DefaultContentText(
                  '${newest.project.name}: ${newest.session.title}',
                  maxLines: 1,
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            AppIcons.forward,
            size: AppSizes.iconMedium,
            color: AppColors.textSecondary,
          ),
        ],
      ),
    );
  }
}
