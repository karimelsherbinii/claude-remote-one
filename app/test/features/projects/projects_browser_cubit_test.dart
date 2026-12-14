import 'package:command_center/features/projects/domain/entities/project.dart';
import 'package:command_center/features/projects/domain/entities/project_session.dart';
import 'package:command_center/features/projects/domain/entities/session_live_status.dart';
import 'package:command_center/features/projects/presentation/cubit/projects_browser_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

Project _project(String name, SessionLiveStatus status) => Project(
  name: name,
  rootPath: null,
  lastActivity: DateTime(2026, 11, 24),
  sessions: [
    ProjectSession(
      id: name,
      title: 'session',
      branch: 'main',
      lastActivity: DateTime(2026, 11, 24),
      liveStatus: status,
    ),
  ],
);

void main() {
  final projects = [
    _project('notes-app', SessionLiveStatus.offline),
    _project('Booking App', SessionLiveStatus.waiting),
    _project('storefront', SessionLiveStatus.busy),
  ];

  test('opens on the first project waiting on the owner', () {
    final cubit = ProjectsBrowserCubit();
    expect(cubit.selectedFrom(projects)?.name, 'Booking App');
  });

  test('keeps the project the owner picked', () {
    final cubit = ProjectsBrowserCubit()..select(projects.last);
    expect(cubit.selectedFrom(projects)?.name, 'storefront');
  });

  test('search ignores case', () {
    final cubit = ProjectsBrowserCubit()..search('BOOK');
    expect(cubit.filter(projects).map((project) => project.name), [
      'Booking App',
    ]);
  });
}
