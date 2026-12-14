import 'package:flutter/material.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import 'projects_stat_tile.dart';

/// Running sessions, things waiting on the owner, and projects that moved today.
class ProjectsStatsRow extends StatelessWidget {
  final int runningSessionCount;
  final int waitingCount;
  final int movedTodayCount;

  const ProjectsStatsRow({
    super.key,
    required this.runningSessionCount,
    required this.waitingCount,
    required this.movedTodayCount,
  });

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.small + AppSpacing.hairline,
        children: [
          Expanded(
            child: ProjectsStatTile(
              value: runningSessionCount,
              label: AppStrings.openSessionsStat,
              valueColor: AppColors.accent,
            ),
          ),
          Expanded(
            child: ProjectsStatTile(
              value: waitingCount,
              label: AppStrings.waitingOnYouStat,
              valueColor: AppColors.attention,
            ),
          ),
          Expanded(
            child: ProjectsStatTile(
              value: movedTodayCount,
              label: AppStrings.movedTodayStat,
            ),
          ),
        ],
      ),
    );
  }
}
