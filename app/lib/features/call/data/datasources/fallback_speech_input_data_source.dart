import 'package:injectable/injectable.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/utils/diagnostics_log.dart';
import '../../domain/entities/speech_input_event.dart';
import 'device_speech_input_data_source.dart';
import 'hub_speech_input_data_source.dart';

/// Hears the owner through the hub's Egyptian recognizer. If the hub cannot
/// transcribe (not set up, Azure down, offline), the turn is retried and the
/// rest of the session uses the device's own recognizer, so a call keeps going.
@LazySingleton(as: SpeechInputDataSource)
class FallbackSpeechInputDataSource implements SpeechInputDataSource {
  final HubSpeechInputDataSource _hubRecognizer;
  final DeviceSpeechInputDataSource _deviceRecognizer;
  bool _hubRecognizerFailed = false;

  FallbackSpeechInputDataSource(this._hubRecognizer, this._deviceRecognizer);

  @override
  Stream<SpeechInputEvent> listenForOneSentence() async* {
    if (_hubRecognizerFailed) {
      yield* _deviceRecognizer.listenForOneSentence();
      return;
    }
    try {
      // `await for`, not `yield*`: only this way do the hub's errors reach
      // the catch clauses below.
      await for (final event in _hubRecognizer.listenForOneSentence()) {
        yield event;
      }
    } on ServerException catch (error) {
      _switchToDevice('hub could not transcribe (${error.statusCode})');
      yield const SpeechTurnFailedToStart();
    } on NetworkException catch (error) {
      _switchToDevice('hub unreachable (${error.message})');
      yield const SpeechTurnFailedToStart();
    }
  }

  @override
  Future<void> stopListening() async {
    await Future.wait([
      _hubRecognizer.stopListening(),
      _deviceRecognizer.stopListening(),
    ]);
  }

  void _switchToDevice(String reason) {
    _hubRecognizerFailed = true;
    DiagnosticsLog.write('speech-in', '$reason, using device recognizer');
  }
}
