import 'package:injectable/injectable.dart';

import '../../../../core/utils/spoken_text.dart';
import '../repositories/speech_output_repository.dart';

/// Starts making the voice for [text] now, so it plays without a wait when
/// its turn comes (the next sentence while the current one is spoken).
@injectable
class PrepareSpeech {
  final SpeechOutputRepository _repository;

  PrepareSpeech(this._repository);

  void call(String text) {
    final spoken = SpokenText.clean(text);
    if (spoken.isNotEmpty) _repository.prepare(spoken);
  }
}
