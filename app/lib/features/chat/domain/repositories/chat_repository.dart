import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../entities/manager_event.dart';
import '../entities/manager_message.dart';

abstract interface class ChatRepository {
  /// Sends [message] to the manager; its reply arrives as a stream of events.
  Stream<Either<Failure, ManagerEvent>> sendMessage(ManagerMessage message);

  /// Starts a fresh conversation with the manager.
  Future<Either<Failure, Unit>> resetConversation();
}
