import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';

import '../repositories/claude_account_repository.dart';

@injectable
class StartClaudeSignIn implements UseCase<Uri, NoParams> {
  final ClaudeAccountRepository _repository;

  StartClaudeSignIn(this._repository);

  @override
  Future<Either<Failure, Uri>> call(NoParams params) =>
      _repository.startSignIn();
}
