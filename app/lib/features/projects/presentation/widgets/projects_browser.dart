import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/project.dart';
import '../../domain/entities/waiting_session.dart';
import '../cubit/projects_browser_cubit.dart';
import '../cubit/projects_browser_state.dart';
import '../cubit/projects_state.dart';
import 'project_detail_panel.dart';
import 'projects_grid.dart';
import 'projects_search_field.dart';
import 'projects_stats_row.dart';

/// Mac projects screen: title and search, the numbers, a grid, and the
/// selected project's panel.
class ProjectsBrowser extends StatelessWidget {
  final ProjectsLoaded state;
  final ValueChanged<Project> onAskAboutProject;
  final ValueChanged<WaitingSession> onAskAboutWaitingSession;

  const ProjectsBrowser({
    super.key,
    required this.state,
    required this.onAskAboutProject,
    required this.onAskAboutWaitingSession,
  });

  @override
  Widget build(BuildContext context) {
    final browserCubit = context.read<ProjectsBrowserCubit>();
    return BlocBuilder<ProjectsBrowserCubit, ProjectsBrowserState>(
      builder: (context, _) {
        final visibleProjects = browserCubit.filter(state.projects);
        final selected = browserCubit.selectedFrom(state.projects);
        return Row(
          children: [
            Expanded(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.section,
                  AppSpacing.section - AppSpacing.extraSmall,
                  AppSpacing.section,
                  0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.screenEdge,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppSpacing.large,
                      runSpacing: AppSpacing.medium,
                      children: [
                        Text(
                          AppStrings.projectsTab,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        ProjectsSearchField(onChanged: browserCubit.search),
                      ],
                    ),
                    ProjectsStatsRow(
                      runningSessionCount: state.runningSessionCount,
                      waitingCount: state.waitingSessions.length,
                      movedTodayCount: state.countMovedToday(DateTime.now()),
                    ),
                    Expanded(
                      child: ProjectsGrid(
                        projects: visibleProjects,
                        selectedProject: selected,
                        onSelect: browserCubit.select,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (selected != null)
              ProjectDetailPanel(
                project: selected,
                onAskAboutWaitingSession: onAskAboutWaitingSession,
                onAskForNews: () => onAskAboutProject(selected),
              ),
          ],
        );
      },
    );
  }
}
