import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/exception_to_failure_mapper.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/manager_event.dart';
import '../../domain/entities/manager_message.dart';
import '../../domain/repositories/chat_repository.dart';
import '../datasources/manager_remote_data_source.dart';

@LazySingleton(as: ChatRepository)
class ChatRepositoryImpl implements ChatRepository {
  final ManagerRemoteDataSource _remoteDataSource;

  ChatRepositoryImpl(this._remoteDataSource);

  @override
  Stream<Either<Failure, ManagerEvent>> sendMessage(
    ManagerMessage message,
  ) async* {
    try {
      await for (final event in _remoteDataSource.sendMessage(message)) {
        yield Right(event);
      }
    } catch (error) {
      yield Left(mapExceptionToFailure(error));
    }
  }

  @override
  Future<Either<Failure, Unit>> resetConversation() async {
    try {
      await _remoteDataSource.resetConversation();
      return const Right(unit);
    } catch (error) {
      return Left(mapExceptionToFailure(error));
    }
  }
}
