import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/error/exception_to_failure_mapper.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/claude_account.dart';
import '../../domain/repositories/claude_account_repository.dart';
import '../datasources/claude_account_remote_data_source.dart';

@LazySingleton(as: ClaudeAccountRepository)
class ClaudeAccountRepositoryImpl implements ClaudeAccountRepository {
  final ClaudeAccountRemoteDataSource _remoteDataSource;

  ClaudeAccountRepositoryImpl(this._remoteDataSource);

  @override
  Future<Either<Failure, ClaudeAccount>> getAccount() =>
      _guard(_remoteDataSource.getAccount);

  @override
  Future<Either<Failure, Uri>> startSignIn() =>
      _guard(_remoteDataSource.startSignIn);

  @override
  Future<Either<Failure, ClaudeAccount>> completeSignIn(String code) async {
    try {
      return Right(await _remoteDataSource.completeSignIn(code));
    } on ServerException catch (error) {
      // 400: Claude refused the code (wrong, partial, or expired).
      if (error.statusCode == 400) {
        return const Left(
          ValidationFailure(AppStrings.claudeSignInCodeRejected),
        );
      }
      return Left(mapExceptionToFailure(error));
    } catch (error) {
      return Left(mapExceptionToFailure(error));
    }
  }

  @override
  Future<Either<Failure, Unit>> cancelSignIn() => _guard(() async {
    await _remoteDataSource.cancelSignIn();
    return unit;
  });

  Future<Either<Failure, T>> _guard<T>(Future<T> Function() action) async {
    try {
      return Right(await action());
    } catch (error) {
      return Left(mapExceptionToFailure(error));
    }
  }
}
