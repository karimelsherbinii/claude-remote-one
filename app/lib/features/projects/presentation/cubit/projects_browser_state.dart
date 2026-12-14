import 'package:equatable/equatable.dart';

/// Mac projects screen: what is typed in the search box, and which project
/// the detail panel shows.
class ProjectsBrowserState extends Equatable {
  final String query;
  final String? selectedProjectName;

  const ProjectsBrowserState({this.query = '', this.selectedProjectName});

  ProjectsBrowserState copyWith({String? query, String? selectedProjectName}) {
    return ProjectsBrowserState(
      query: query ?? this.query,
      selectedProjectName: selectedProjectName ?? this.selectedProjectName,
    );
  }

  @override
  List<Object?> get props => [query, selectedProjectName];
}
