import 'package:flutter/material.dart';

import '../../../../core/widgets/default_content_text.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/relative_time_formatter.dart';
import '../../../../core/widgets/default_surface_card.dart';
import '../../domain/entities/project.dart';
import 'session_live_status_label.dart';

/// A project: name and status on top; its lead session and last activity below.
class ProjectCard extends StatelessWidget {
  final Project project;
  final VoidCallback onTap;

  /// Mac: the project shown in the detail panel.
  final bool isSelected;

  const ProjectCard({
    super.key,
    required this.project,
    required this.onTap,
    this.isSelected = false,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final secondaryStyle = textTheme.bodySmall?.copyWith(
      color: AppColors.textSecondary,
    );
    final leadSession = project.leadSession;
    return DefaultSurfaceCard(
      onTap: onTap,
      tone: isSelected
          ? DefaultSurfaceTone.selected
          : DefaultSurfaceTone.neutral,
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.large,
        vertical: AppSpacing.medium + AppSpacing.hairline,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        spacing: AppSpacing.compact,
        children: [
          Row(
            spacing: AppSpacing.small,
            children: [
              Expanded(
                child: DefaultContentText(
                  project.name,
                  style: textTheme.titleSmall,
                  maxLines: 1,
                ),
              ),
              SessionLiveStatusLabel(status: project.liveStatus),
            ],
          ),
          Row(
            spacing: AppSpacing.small,
            children: [
              Expanded(
                child: DefaultContentText(
                  leadSession?.title ?? '',
                  style: secondaryStyle,
                  maxLines: 1,
                ),
              ),
              Text(
                RelativeTimeFormatter.format(project.lastActivity),
                style: secondaryStyle,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
