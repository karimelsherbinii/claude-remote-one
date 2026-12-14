import 'package:equatable/equatable.dart';

import 'project_session.dart';
import 'session_live_status.dart';

class Project extends Equatable {
  final String name;
  final String? rootPath;
  final DateTime lastActivity;
  final List<ProjectSession> sessions;

  const Project({
    required this.name,
    required this.rootPath,
    required this.lastActivity,
    required this.sessions,
  });

  int get runningSessionCount =>
      sessions.where((session) => session.isRunning).length;

  bool get hasRunningSessions => runningSessionCount > 0;

  /// The most urgent status among its sessions.
  SessionLiveStatus get liveStatus => sessions.fold(
    SessionLiveStatus.offline,
    (mostUrgent, session) => session.liveStatus.isMoreUrgentThan(mostUrgent)
        ? session.liveStatus
        : mostUrgent,
  );

  Iterable<ProjectSession> get waitingSessions => sessions.where(
    (session) => session.liveStatus == SessionLiveStatus.waiting,
  );

  /// The session the owner most likely cares about: the most urgent, then the newest.
  ProjectSession? get leadSession {
    if (sessions.isEmpty) return null;
    return sessions.reduce(
      (lead, session) =>
          session.liveStatus.isMoreUrgentThan(lead.liveStatus) ? session : lead,
    );
  }

  @override
  List<Object?> get props => [name, rootPath, lastActivity, sessions];
}
