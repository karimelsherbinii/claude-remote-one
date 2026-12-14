import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/claude_account.dart';
import '../repositories/claude_account_repository.dart';

@injectable
class CompleteClaudeSignIn implements UseCase<ClaudeAccount, String> {
  final ClaudeAccountRepository _repository;

  CompleteClaudeSignIn(this._repository);

  @override
  Future<Either<Failure, ClaudeAccount>> call(String code) =>
      _repository.completeSignIn(code);
}
