import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/exception_to_failure_mapper.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/hub_status.dart';
import '../../domain/repositories/hub_status_repository.dart';
import '../datasources/hub_status_remote_data_source.dart';

@LazySingleton(as: HubStatusRepository)
class HubStatusRepositoryImpl implements HubStatusRepository {
  final HubStatusRemoteDataSource _remoteDataSource;

  HubStatusRepositoryImpl(this._remoteDataSource);

  @override
  Future<Either<Failure, HubStatus>> checkStatus() async {
    try {
      return Right(await _remoteDataSource.fetchStatus());
    } catch (error) {
      return Left(mapExceptionToFailure(error));
    }
  }
}
