import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/speech_input_event.dart';
import '../repositories/speech_input_repository.dart';

@injectable
class ListenForOneSentence
    implements StreamUseCase<SpeechInputEvent, NoParams> {
  final SpeechInputRepository _repository;

  ListenForOneSentence(this._repository);

  @override
  Stream<Either<Failure, SpeechInputEvent>> call(NoParams params) =>
      _repository.listenForOneSentence();
}
