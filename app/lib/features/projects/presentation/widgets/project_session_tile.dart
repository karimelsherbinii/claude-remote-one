import 'package:flutter/material.dart';

import '../../../../core/widgets/default_content_text.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_sizes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/default_status_dot.dart';
import '../../domain/entities/project_session.dart';
import '../extensions/session_live_status_appearance.dart';

/// One session in the Mac project panel: title, git branch, and status.
class ProjectSessionTile extends StatelessWidget {
  final ProjectSession session;

  const ProjectSessionTile({super.key, required this.session});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final branch = session.branch;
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
                  session.title,
                  maxLines: 1,
                  style: textTheme.bodyMedium,
                ),
                if (branch != null && branch.isNotEmpty)
                  Text(
                    branch,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textDirection: TextDirection.ltr,
                    style: textTheme.labelMedium?.copyWith(
                      color: AppColors.textFaint,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
              ],
            ),
          ),
          Text(
            session.liveStatus.label,
            style: textTheme.labelMedium?.copyWith(
              color: session.liveStatus.labelColor,
            ),
          ),
        ],
      ),
    );
  }
}
