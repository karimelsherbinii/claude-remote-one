import 'package:flutter/material.dart';

import '../../../../core/widgets/default_content_text.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_sizes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/relative_time_formatter.dart';
import '../../../../core/widgets/default_status_dot.dart';
import '../../domain/entities/project.dart';
import '../../domain/entities/project_session.dart';
import '../extensions/session_live_status_appearance.dart';

/// A running session in the Mac "today" panel: project, what it is on, when.
class ActiveSessionRow extends StatelessWidget {
  final Project project;
  final ProjectSession session;

  const ActiveSessionRow({
    super.key,
    required this.project,
    required this.session,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final mutedStyle = textTheme.labelMedium?.copyWith(
      color: AppColors.textSecondary,
      fontWeight: FontWeight.w400,
    );
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: AppSizes.navigationItemHeight),
      child: Row(
        spacing: AppSpacing.small + AppSpacing.hairline,
        children: [
          DefaultStatusDot(
            color: session.liveStatus.dotColor,
            diameter: AppSizes.smallStatusDot,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.hairline,
              children: [
                DefaultContentText(
                  project.name,
                  maxLines: 1,
                  style: textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                DefaultContentText(
                  session.title,
                  maxLines: 1,
                  style: mutedStyle,
                ),
              ],
            ),
          ),
          Text(
            RelativeTimeFormatter.format(session.lastActivity),
            style: mutedStyle?.copyWith(color: AppColors.textFaint),
          ),
        ],
      ),
    );
  }
}
