import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/exception_to_failure_mapper.dart';
import '../../../../core/error/failures.dart';
import '../../domain/repositories/assistant_identity_repository.dart';
import '../datasources/assistant_identity_remote_data_source.dart';

@LazySingleton(as: AssistantIdentityRepository)
class AssistantIdentityRepositoryImpl implements AssistantIdentityRepository {
  final AssistantIdentityRemoteDataSource _remoteDataSource;

  AssistantIdentityRepositoryImpl(this._remoteDataSource);

  @override
  Future<Either<Failure, String>> getName() async {
    try {
      return Right(await _remoteDataSource.getName());
    } catch (error) {
      return Left(mapExceptionToFailure(error));
    }
  }
}
