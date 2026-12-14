import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/exception_to_failure_mapper.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/network/hub_credentials.dart';
import '../../domain/repositories/hub_connection_repository.dart';
import '../datasources/hub_connection_local_data_source.dart';

@LazySingleton(as: HubConnectionRepository)
class HubConnectionRepositoryImpl implements HubConnectionRepository {
  final HubConnectionLocalDataSource _localDataSource;

  HubConnectionRepositoryImpl(this._localDataSource);

  @override
  Future<Either<Failure, HubCredentials>> getSavedConnection() async {
    try {
      return Right(await _localDataSource.readCredentials());
    } catch (error) {
      return Left(mapExceptionToFailure(error));
    }
  }

  @override
  Future<Either<Failure, Unit>> saveConnection(
    HubCredentials credentials,
  ) async {
    try {
      await _localDataSource.writeCredentials(credentials);
      return const Right(unit);
    } catch (error) {
      return Left(mapExceptionToFailure(error));
    }
  }
}
