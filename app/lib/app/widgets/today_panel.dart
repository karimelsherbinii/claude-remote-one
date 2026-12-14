import 'package:flutter/material.dart';

import '../../core/constants/app_strings.dart';
import '../../core/error/failure_user_message.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_sizes.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/default_section_label.dart';
import '../../core/widgets/default_side_panel.dart';
import '../../features/projects/domain/entities/waiting_session.dart';
import '../../features/projects/presentation/cubit/projects_state.dart';
import '../../features/projects/presentation/widgets/active_session_row.dart';
import '../../features/projects/presentation/widgets/waiting_session_card.dart';

/// Mac home side panel "النهارده": what waits on the owner, then what is running.
class TodayPanel extends StatelessWidget {
  static const int _visibleActiveSessionCount = 6;

  final ProjectsState projectsState;
  final ValueChanged<WaitingSession> onAskAboutWaitingSession;
  final VoidCallback onOpenProjects;

  const TodayPanel({
    super.key,
    required this.projectsState,
    required this.onAskAboutWaitingSession,
    required this.onOpenProjects,
  });

  @override
  Widget build(BuildContext context) {
    final state = projectsState;
    final waitingSessions = state is ProjectsLoaded
        ? state.waitingSessions
        : const <WaitingSession>[];
    final activeSessions = state is ProjectsLoaded
        ? state.activeSessions.take(_visibleActiveSessionCount).toList()
        : const [];
    return DefaultSidePanel(
      title: AppStrings.today,
      width: AppSizes.sidePanelWidth,
      footer: OutlinedButton(
        onPressed: onOpenProjects,
        child: const Text(AppStrings.allProjects),
      ),
      child: ListView(
        children: [
          if (waitingSessions.isEmpty && activeSessions.isEmpty)
            Text(
              switch (state) {
                ProjectsFailed(:final failure) => failure.userMessage,
                ProjectsLoading() => AppStrings.connectingToLaptop,
                ProjectsLoaded() => AppStrings.todayEmpty,
              },
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
          if (waitingSessions.isNotEmpty) ...[
            DefaultSectionLabel(
              text: AppStrings.waitingOnYouCount(waitingSessions.length),
              color: AppColors.attention,
            ),
            for (final waiting in waitingSessions) ...[
              SizedBox(height: AppSpacing.small + AppSpacing.hairline),
              WaitingSessionCard(
                waiting: waiting,
                onAskManager: () => onAskAboutWaitingSession(waiting),
              ),
            ],
            SizedBox(height: AppSpacing.extraLarge),
          ],
          if (activeSessions.isNotEmpty) ...[
            const DefaultSectionLabel(text: AppStrings.runningNow),
            SizedBox(height: AppSpacing.compact),
            for (final (index, active) in activeSessions.indexed) ...[
              if (index > 0) const Divider(),
              ActiveSessionRow(
                project: active.project,
                session: active.session,
              ),
            ],
          ],
        ],
      ),
    );
  }
}
