import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';

import '../repositories/claude_account_repository.dart';

@injectable
class CancelClaudeSignIn implements UseCase<Unit, NoParams> {
  final ClaudeAccountRepository _repository;

  CancelClaudeSignIn(this._repository);

  @override
  Future<Either<Failure, Unit>> call(NoParams params) =>
      _repository.cancelSignIn();
}
