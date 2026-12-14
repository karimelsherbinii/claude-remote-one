import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/project.dart';
import '../../domain/entities/project_session.dart';
import '../../domain/entities/session_live_status.dart';
import '../../domain/entities/waiting_session.dart';

sealed class ProjectsState extends Equatable {
  const ProjectsState();

  @override
  List<Object?> get props => [];
}

class ProjectsLoading extends ProjectsState {
  const ProjectsLoading();
}

class ProjectsLoaded extends ProjectsState {
  final List<Project> projects;

  const ProjectsLoaded(this.projects);

  int get runningSessionCount =>
      projects.fold(0, (total, project) => total + project.runningSessionCount);

  /// Newest first.
  List<WaitingSession> get waitingSessions {
    final waiting = [
      for (final project in projects)
        for (final session in project.waitingSessions)
          WaitingSession(project: project, session: session),
    ];
    waiting.sort(
      (first, second) =>
          second.session.lastActivity.compareTo(first.session.lastActivity),
    );
    return waiting;
  }

  /// Sessions with a running process that are not waiting on the owner,
  /// newest first.
  List<({Project project, ProjectSession session})> get activeSessions {
    final active = [
      for (final project in projects)
        for (final session in project.sessions)
          if (session.isRunning &&
              session.liveStatus != SessionLiveStatus.waiting)
            (project: project, session: session),
    ];
    active.sort(
      (first, second) =>
          second.session.lastActivity.compareTo(first.session.lastActivity),
    );
    return active;
  }

  /// Projects with any activity since local midnight of [now].
  int countMovedToday(DateTime now) {
    final startOfDay = DateTime(now.year, now.month, now.day);
    return projects
        .where((project) => !project.lastActivity.isBefore(startOfDay))
        .length;
  }

  @override
  List<Object?> get props => [projects];
}

class ProjectsFailed extends ProjectsState {
  final Failure failure;

  const ProjectsFailed(this.failure);

  @override
  List<Object?> get props => [failure];
}
