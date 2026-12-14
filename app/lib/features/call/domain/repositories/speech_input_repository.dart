import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../entities/speech_input_event.dart';

abstract interface class SpeechInputRepository {
  /// Listens for one sentence. The stream ends after a final result or silence.
  Stream<Either<Failure, SpeechInputEvent>> listenForOneSentence();

  Future<void> stopListening();
}
