import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../domain/entities/project.dart';
import 'projects_browser_state.dart';

@injectable
class ProjectsBrowserCubit extends Cubit<ProjectsBrowserState> {
  ProjectsBrowserCubit() : super(const ProjectsBrowserState());

  void search(String query) => emit(state.copyWith(query: query));

  void select(Project project) =>
      emit(state.copyWith(selectedProjectName: project.name));

  /// Projects whose name contains the query, ignoring case.
  List<Project> filter(List<Project> projects) {
    final query = state.query.trim().toLowerCase();
    if (query.isEmpty) return projects;
    return projects
        .where((project) => project.name.toLowerCase().contains(query))
        .toList();
  }

  /// The picked project, or the first one waiting on the owner, or the first.
  Project? selectedFrom(List<Project> projects) {
    if (projects.isEmpty) return null;
    for (final project in projects) {
      if (project.name == state.selectedProjectName) return project;
    }
    for (final project in projects) {
      if (project.waitingSessions.isNotEmpty) return project;
    }
    return projects.first;
  }
}
