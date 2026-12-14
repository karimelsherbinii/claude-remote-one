import 'package:command_center/features/projects/data/models/project_model.dart';
import 'package:command_center/features/projects/domain/entities/session_live_status.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('maps hub JSON to a project with live statuses', () {
    final project = ProjectModel.fromJson({
      'project': 'storefront',
      'root': '/Users/k/storefront',
      'lastActivity': 1795190000000,
      'liveCount': 1,
      'sessions': [
        {
          'sessionId': 'a',
          'title': 'Push',
          'branch': 'feat/push',
          'lastModified': 1795190000000,
          'live': 'busy',
        },
        {
          'sessionId': 'b',
          'title': 'Old',
          'branch': null,
          'lastModified': 1795100000000,
          'live': null,
        },
      ],
    }).toEntity();

    expect(project.name, 'storefront');
    expect(project.sessions.first.liveStatus, SessionLiveStatus.busy);
    expect(project.sessions.last.liveStatus, SessionLiveStatus.offline);
    expect(project.runningSessionCount, 1);
    expect(project.hasRunningSessions, isTrue);
  });
}
