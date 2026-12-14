import 'package:injectable/injectable.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/network/hub_api_client.dart';
import '../models/project_model.dart';

abstract interface class ProjectsRemoteDataSource {
  Future<List<ProjectModel>> fetchProjects();
}

@LazySingleton(as: ProjectsRemoteDataSource)
class HubProjectsRemoteDataSource implements ProjectsRemoteDataSource {
  final HubApiClient _hubApiClient;

  HubProjectsRemoteDataSource(this._hubApiClient);

  @override
  Future<List<ProjectModel>> fetchProjects() async {
    final json = await _hubApiClient.getJson('/api/projects');
    try {
      return (json['projects'] as List<dynamic>)
          .map(
            (project) => ProjectModel.fromJson(project as Map<String, dynamic>),
          )
          .toList();
    } on TypeError catch (error) {
      throw ParsingException(error.toString());
    }
  }
}
