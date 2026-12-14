import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../entities/project.dart';

abstract interface class ProjectsRepository {
  /// Every project with Claude Code sessions on the Mac, most recent first.
  Future<Either<Failure, List<Project>>> getProjects();
}
