import 'package:audio_session/audio_session.dart';

/// One audio session shared by the microphone and the speaker during a call
/// (iOS needs play-and-record, or speaking would cut the microphone off).
///
/// The call takes turns (the microphone is closed while the manager talks),
/// so it does not use the voice-chat / voice-communication modes: their echo
/// processing narrows and compresses the manager's voice on the speaker.
abstract final class CallAudioSession {
  static Future<void> configure() async {
    final session = await AudioSession.instance;
    await session.configure(
      AudioSessionConfiguration(
        avAudioSessionCategory: AVAudioSessionCategory.playAndRecord,
        avAudioSessionCategoryOptions:
            AVAudioSessionCategoryOptions.defaultToSpeaker |
            AVAudioSessionCategoryOptions.allowBluetoothA2dp,
        avAudioSessionMode: AVAudioSessionMode.defaultMode,
        androidAudioAttributes: const AndroidAudioAttributes(
          contentType: AndroidAudioContentType.speech,
          usage: AndroidAudioUsage.assistant,
        ),
        androidAudioFocusGainType: AndroidAudioFocusGainType.gain,
      ),
    );
  }
}
