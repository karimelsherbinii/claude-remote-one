import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/claude_account.dart';
import '../repositories/claude_account_repository.dart';

@injectable
class GetClaudeAccount implements UseCase<ClaudeAccount, NoParams> {
  final ClaudeAccountRepository _repository;

  GetClaudeAccount(this._repository);

  @override
  Future<Either<Failure, ClaudeAccount>> call(NoParams params) =>
      _repository.getAccount();
}
