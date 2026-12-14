import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../repositories/chat_repository.dart';

@injectable
class ResetManagerConversation implements UseCase<Unit, NoParams> {
  final ChatRepository _repository;

  ResetManagerConversation(this._repository);

  @override
  Future<Either<Failure, Unit>> call(NoParams params) =>
      _repository.resetConversation();
}
