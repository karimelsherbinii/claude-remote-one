import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/project.dart';
import '../repositories/projects_repository.dart';

@injectable
class GetProjects implements UseCase<List<Project>, NoParams> {
  final ProjectsRepository _repository;

  GetProjects(this._repository);

  @override
  Future<Either<Failure, List<Project>>> call(NoParams params) =>
      _repository.getProjects();
}
