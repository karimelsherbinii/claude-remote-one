import 'dart:io';

import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../core/error/exception_to_failure_mapper.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/manager_update.dart';
import '../../domain/repositories/manager_updates_repository.dart';
import '../datasources/manager_updates_remote_data_source.dart';

@LazySingleton(as: ManagerUpdatesRepository)
class ManagerUpdatesRepositoryImpl implements ManagerUpdatesRepository {
  final ManagerUpdatesRemoteDataSource _remoteDataSource;

  ManagerUpdatesRepositoryImpl(this._remoteDataSource);

  @override
  Future<Either<Failure, List<ManagerUpdate>>> getUpdates({
    required int after,
  }) async {
    try {
      return Right(await _remoteDataSource.getUpdates(after: after));
    } catch (error) {
      return Left(mapExceptionToFailure(error));
    }
  }

  @override
  Future<Either<Failure, String>> getVoiceNoteFile(int updateId) async {
    try {
      // macOS hands out a cache folder that may not exist yet.
      final directory = Directory(
        '${(await getTemporaryDirectory()).path}/voice-notes',
      );
      await directory.create(recursive: true);
      final file = File('${directory.path}/$updateId.m4a');
      if (!await file.exists()) {
        final audio = await _remoteDataSource.downloadVoiceNote(updateId);
        await file.writeAsBytes(audio, flush: true);
      }
      return Right(file.path);
    } catch (error) {
      return Left(mapExceptionToFailure(error));
    }
  }
}
