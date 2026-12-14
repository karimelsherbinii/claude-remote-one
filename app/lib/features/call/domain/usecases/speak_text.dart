import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../../../../core/utils/spoken_text.dart';
import '../repositories/speech_output_repository.dart';

/// Reads text aloud, without markdown marks a voice would pronounce.
@injectable
class SpeakText implements UseCase<Unit, String> {
  final SpeechOutputRepository _repository;

  SpeakText(this._repository);

  @override
  Future<Either<Failure, Unit>> call(String text) {
    final spoken = SpokenText.clean(text);
    if (spoken.isEmpty) return Future.value(const Right(unit));
    return _repository.speak(spoken);
  }
}
