import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/manager_event.dart';
import '../entities/manager_message.dart';
import '../repositories/chat_repository.dart';

@injectable
class SendMessageToManager
    implements StreamUseCase<ManagerEvent, ManagerMessage> {
  final ChatRepository _repository;

  SendMessageToManager(this._repository);

  @override
  Stream<Either<Failure, ManagerEvent>> call(ManagerMessage message) =>
      _repository.sendMessage(
        ManagerMessage(text: message.text.trim(), channel: message.channel),
      );
}
