import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/exception_to_failure_mapper.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/project.dart';
import '../../domain/repositories/projects_repository.dart';
import '../datasources/projects_remote_data_source.dart';

@LazySingleton(as: ProjectsRepository)
class ProjectsRepositoryImpl implements ProjectsRepository {
  /// Folders that hold Claude's own throwaway runs, not the owner's projects.
  static const Set<String> _hiddenProjectNames = {
    'tmp',
    'scratch',
    'manager-home',
  };

  final ProjectsRemoteDataSource _remoteDataSource;

  ProjectsRepositoryImpl(this._remoteDataSource);

  @override
  Future<Either<Failure, List<Project>>> getProjects() async {
    try {
      final models = await _remoteDataSource.fetchProjects();
      return Right(
        models
            .where((model) => !_hiddenProjectNames.contains(model.project))
            .map((model) => model.toEntity())
            .toList(),
      );
    } catch (error) {
      return Left(mapExceptionToFailure(error));
    }
  }
}
