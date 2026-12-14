import 'package:injectable/injectable.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/utils/diagnostics_log.dart';
import 'device_speech_output_data_source.dart';
import 'hub_speech_output_data_source.dart';

/// Speaks with the hub's Egyptian voice; when that fails for any reason (not
/// set up, Azure down, offline, the audio could not be played) the device's
/// own voice says it instead, so a call never goes silent.
@LazySingleton(as: SpeechOutputDataSource)
class FallbackSpeechOutputDataSource implements SpeechOutputDataSource {
  final HubSpeechOutputDataSource _hubVoice;
  final DeviceSpeechOutputDataSource _deviceVoice;

  FallbackSpeechOutputDataSource(this._hubVoice, this._deviceVoice);

  /// Quiet time after a reply before the call listens again, so the last
  /// syllable and the room's echo are not recorded as the owner's sentence.
  static const Duration _echoTail = Duration(milliseconds: 400);

  @override
  Future<void> speak(String text) async {
    await _speakWithAnyVoice(text);
    await Future<void>.delayed(_echoTail);
  }

  Future<void> _speakWithAnyVoice(String text) async {
    try {
      await _hubVoice.speak(text);
    } on ServerException catch (error) {
      DiagnosticsLog.write(
        'speech-out',
        'hub voice unavailable (${error.statusCode}), using device voice',
      );
      await _deviceVoice.speak(text);
    } on NetworkException catch (error) {
      DiagnosticsLog.write(
        'speech-out',
        'hub voice unreachable (${error.message}), using device voice',
      );
      await _deviceVoice.speak(text);
    } on UnauthorizedException {
      // A wrong token is a setup problem the owner must see, not hide.
      rethrow;
    } catch (error) {
      // Saving or playing the audio failed on this device.
      DiagnosticsLog.write(
        'speech-out',
        'hub voice could not play ($error), using device voice',
      );
      await _deviceVoice.speak(text);
    }
  }

  @override
  void prepare(String text) => _hubVoice.prepare(text);

  @override
  Future<void> stopSpeaking() async {
    await Future.wait([_hubVoice.stopSpeaking(), _deviceVoice.stopSpeaking()]);
  }
}
