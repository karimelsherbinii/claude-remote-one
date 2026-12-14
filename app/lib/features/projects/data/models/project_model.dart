import '../../domain/entities/project.dart';
import 'project_session_model.dart';

/// A project as the hub sends it (`GET /api/projects` → projects[]).
class ProjectModel {
  final String project;
  final String? root;
  final int lastActivityMilliseconds;
  final List<ProjectSessionModel> sessions;

  const ProjectModel({
    required this.project,
    required this.root,
    required this.lastActivityMilliseconds,
    required this.sessions,
  });

  factory ProjectModel.fromJson(Map<String, dynamic> json) {
    return ProjectModel(
      project: json['project'] as String,
      root: json['root'] as String?,
      lastActivityMilliseconds: (json['lastActivity'] as num).toInt(),
      sessions: (json['sessions'] as List<dynamic>)
          .map(
            (session) =>
                ProjectSessionModel.fromJson(session as Map<String, dynamic>),
          )
          .toList(),
    );
  }

  Project toEntity() {
    return Project(
      name: project,
      rootPath: root,
      lastActivity: DateTime.fromMillisecondsSinceEpoch(
        lastActivityMilliseconds,
      ),
      sessions: sessions.map((session) => session.toEntity()).toList(),
    );
  }
}
