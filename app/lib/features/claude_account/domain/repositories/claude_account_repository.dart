import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../entities/claude_account.dart';

abstract interface class ClaudeAccountRepository {
  Future<Either<Failure, ClaudeAccount>> getAccount();

  /// Starts signing in on the Mac; returns the Claude page to open.
  Future<Either<Failure, Uri>> startSignIn();

  /// Finishes signing in with the code Claude showed; returns the new account.
  Future<Either<Failure, ClaudeAccount>> completeSignIn(String code);

  Future<Either<Failure, Unit>> cancelSignIn();
}
