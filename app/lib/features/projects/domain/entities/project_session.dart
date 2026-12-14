import 'package:equatable/equatable.dart';

import 'session_live_status.dart';

class ProjectSession extends Equatable {
  final String id;
  final String title;
  final String? branch;
  final DateTime lastActivity;
  final SessionLiveStatus liveStatus;

  const ProjectSession({
    required this.id,
    required this.title,
    required this.branch,
    required this.lastActivity,
    required this.liveStatus,
  });

  bool get isRunning => liveStatus != SessionLiveStatus.offline;

  @override
  List<Object?> get props => [id, title, branch, lastActivity, liveStatus];
}
