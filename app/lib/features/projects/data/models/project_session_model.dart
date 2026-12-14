import '../../domain/entities/project_session.dart';
import '../../domain/entities/session_live_status.dart';

/// A session as the hub sends it (`GET /api/projects` → sessions[]).
class ProjectSessionModel {
  final String sessionId;
  final String title;
  final String? branch;
  final int lastModifiedMilliseconds;
  final String? live;

  const ProjectSessionModel({
    required this.sessionId,
    required this.title,
    required this.branch,
    required this.lastModifiedMilliseconds,
    required this.live,
  });

  factory ProjectSessionModel.fromJson(Map<String, dynamic> json) {
    return ProjectSessionModel(
      sessionId: json['sessionId'] as String,
      title: (json['title'] as String?) ?? '',
      branch: json['branch'] as String?,
      lastModifiedMilliseconds: (json['lastModified'] as num).toInt(),
      live: json['live'] as String?,
    );
  }

  ProjectSession toEntity() {
    return ProjectSession(
      id: sessionId,
      title: title,
      branch: branch,
      lastActivity: DateTime.fromMillisecondsSinceEpoch(
        lastModifiedMilliseconds,
      ),
      liveStatus: _liveStatusFrom(live),
    );
  }

  static SessionLiveStatus _liveStatusFrom(String? value) {
    return switch (value) {
      'busy' => SessionLiveStatus.busy,
      'idle' => SessionLiveStatus.idle,
      'waiting' => SessionLiveStatus.waiting,
      null => SessionLiveStatus.offline,
      // A running process in a state the hub did not classify.
      _ => SessionLiveStatus.idle,
    };
  }
}
