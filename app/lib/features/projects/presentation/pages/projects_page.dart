import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/default_content_width.dart';
import '../../../../core/widgets/default_failure_view.dart';
import '../../../../core/widgets/default_loading_view.dart';
import '../../../../core/widgets/default_message_view.dart';
import '../../../../core/widgets/default_screen_header.dart';
import '../../domain/entities/project.dart';
import '../../domain/entities/waiting_session.dart';
import '../cubit/projects_cubit.dart';
import '../cubit/projects_state.dart';
import '../widgets/projects_browser.dart';
import '../widgets/projects_list.dart';
import '../widgets/projects_stats_row.dart';

/// Phone and tablet: a list. Mac: a grid with the selected project beside it.
class ProjectsPage extends StatelessWidget {
  final bool showsDetailPanel;
  final ValueChanged<Project> onAskAboutProject;
  final ValueChanged<WaitingSession> onAskAboutWaitingSession;
  final VoidCallback onOpenConnectionSettings;

  const ProjectsPage({
    super.key,
    required this.showsDetailPanel,
    required this.onAskAboutProject,
    required this.onAskAboutWaitingSession,
    required this.onOpenConnectionSettings,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: BlocBuilder<ProjectsCubit, ProjectsState>(
          builder: (context, state) {
            if (showsDetailPanel &&
                state is ProjectsLoaded &&
                state.projects.isNotEmpty) {
              return ProjectsBrowser(
                state: state,
                onAskAboutProject: onAskAboutProject,
                onAskAboutWaitingSession: onAskAboutWaitingSession,
              );
            }
            return DefaultContentWidth(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const DefaultScreenHeader(title: AppStrings.projectsTab),
                  if (state is ProjectsLoaded && state.projects.isNotEmpty)
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: AppSpacing.screenEdge,
                      ),
                      child: ProjectsStatsRow(
                        runningSessionCount: state.runningSessionCount,
                        waitingCount: state.waitingSessions.length,
                        movedTodayCount: state.countMovedToday(DateTime.now()),
                      ),
                    ),
                  Expanded(
                    child: switch (state) {
                      ProjectsLoading() => const DefaultLoadingView(),
                      ProjectsFailed(:final failure) => DefaultFailureView(
                        failure: failure,
                        onRetry: () => context.read<ProjectsCubit>().refresh(),
                        onOpenConnectionSettings: onOpenConnectionSettings,
                      ),
                      ProjectsLoaded(projects: final projects)
                          when projects.isEmpty =>
                        const DefaultMessageView(
                          icon: AppIcons.noProjects,
                          title: AppStrings.noProjectsTitle,
                          message: AppStrings.noProjectsMessage,
                        ),
                      ProjectsLoaded() => ProjectsList(
                        projects: state.projects,
                        newestWaitingSession: state.waitingSessions.firstOrNull,
                        onRefresh: () => context.read<ProjectsCubit>().refresh(
                          silently: true,
                        ),
                        onProjectTap: onAskAboutProject,
                        onAskAboutWaitingSession: onAskAboutWaitingSession,
                      ),
                    },
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
