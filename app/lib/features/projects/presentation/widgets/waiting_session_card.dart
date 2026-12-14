import 'package:flutter/material.dart';

import '../../../../core/widgets/default_content_text.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/relative_time_formatter.dart';
import '../../../../core/widgets/default_surface_card.dart';
import '../../domain/entities/waiting_session.dart';

/// Amber card for a session blocked on the owner, with a shortcut to ask the
/// manager what it needs.
class WaitingSessionCard extends StatelessWidget {
  final WaitingSession waiting;
  final VoidCallback onAskManager;

  const WaitingSessionCard({
    super.key,
    required this.waiting,
    required this.onAskManager,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final labelStyle = textTheme.labelMedium;
    return DefaultSurfaceCard(
      tone: DefaultSurfaceTone.attention,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.medium,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  AppStrings.waitingOnYouLabel,
                  style: labelStyle?.copyWith(
                    color: AppColors.attention,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                RelativeTimeFormatter.format(waiting.session.lastActivity),
                style: labelStyle?.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.extraSmall,
            children: [
              DefaultContentText(
                waiting.project.name,
                style: textTheme.titleSmall,
              ),
              DefaultContentText(
                waiting.session.title,
                maxLines: 2,
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          FilledButton(
            onPressed: onAskManager,
            child: const Text(AppStrings.askManager),
          ),
        ],
      ),
    );
  }
}
