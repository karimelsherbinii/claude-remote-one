import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';

abstract interface class SpeechOutputRepository {
  /// Speaks [text] and completes when it has been said (or was stopped).
  Future<Either<Failure, Unit>> speak(String text);

  /// Starts making [text]'s audio ahead of [speak]; failures are ignored
  /// (speak simply makes it again).
  void prepare(String text);

  Future<void> stopSpeaking();
}
