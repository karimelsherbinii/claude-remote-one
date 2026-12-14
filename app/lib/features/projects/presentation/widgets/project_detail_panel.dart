import 'package:flutter/material.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_sizes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/relative_time_formatter.dart';
import '../../../../core/widgets/default_section_label.dart';
import '../../../../core/widgets/default_side_panel.dart';
import '../../domain/entities/project.dart';
import '../../domain/entities/waiting_session.dart';
import 'project_session_tile.dart';
import 'waiting_session_card.dart';

/// Mac side panel for the selected project: what waits on the owner there,
/// all its sessions, and a shortcut to ask the manager for news.
class ProjectDetailPanel extends StatelessWidget {
  final Project project;
  final ValueChanged<WaitingSession> onAskAboutWaitingSession;
  final VoidCallback onAskForNews;

  const ProjectDetailPanel({
    super.key,
    required this.project,
    required this.onAskAboutWaitingSession,
    required this.onAskForNews,
  });

  @override
  Widget build(BuildContext context) {
    final waitingSessions = [
      for (final session in project.waitingSessions)
        WaitingSession(project: project, session: session),
    ];
    return DefaultSidePanel(
      title: project.name,
      width: AppSizes.callSidePanelWidth,
      footer: OutlinedButton(
        onPressed: onAskForNews,
        child: const Text(AppStrings.latestNews),
      ),
      child: ListView(
        children: [
          Text(
            AppStrings.projectSummary(
              project.sessions.length,
              RelativeTimeFormatter.format(project.lastActivity),
            ),
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
          for (final waiting in waitingSessions) ...[
            SizedBox(height: AppSpacing.large),
            WaitingSessionCard(
              waiting: waiting,
              onAskManager: () => onAskAboutWaitingSession(waiting),
            ),
          ],
          SizedBox(height: AppSpacing.extraLarge),
          const DefaultSectionLabel(text: AppStrings.sessionsTitle),
          SizedBox(height: AppSpacing.compact),
          for (final (index, session) in project.sessions.indexed) ...[
            if (index > 0) const Divider(),
            ProjectSessionTile(session: session),
          ],
        ],
      ),
    );
  }
}
