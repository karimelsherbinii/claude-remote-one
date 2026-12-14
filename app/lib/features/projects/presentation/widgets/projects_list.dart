import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/project.dart';
import '../../domain/entities/waiting_session.dart';
import 'project_card.dart';
import 'waiting_session_card.dart';

/// The newest waiting session on top, then every project.
class ProjectsList extends StatelessWidget {
  final List<Project> projects;
  final WaitingSession? newestWaitingSession;
  final Future<void> Function() onRefresh;
  final ValueChanged<Project> onProjectTap;
  final ValueChanged<WaitingSession> onAskAboutWaitingSession;

  const ProjectsList({
    super.key,
    required this.projects,
    required this.newestWaitingSession,
    required this.onRefresh,
    required this.onProjectTap,
    required this.onAskAboutWaitingSession,
  });

  @override
  Widget build(BuildContext context) {
    final waiting = newestWaitingSession;
    return RefreshIndicator.adaptive(
      onRefresh: onRefresh,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screenEdge,
          AppSpacing.large,
          AppSpacing.screenEdge,
          AppSpacing.screenEdge,
        ),
        children: [
          if (waiting != null) ...[
            WaitingSessionCard(
              waiting: waiting,
              onAskManager: () => onAskAboutWaitingSession(waiting),
            ),
            SizedBox(height: AppSpacing.medium),
          ],
          for (final project in projects) ...[
            ProjectCard(project: project, onTap: () => onProjectTap(project)),
            SizedBox(height: AppSpacing.small + AppSpacing.hairline),
          ],
        ],
      ),
    );
  }
}
