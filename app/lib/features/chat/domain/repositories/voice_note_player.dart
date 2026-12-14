import '../entities/voice_note_playback.dart';

/// Plays one voice note at a time, apart from the call's speaker.
abstract interface class VoiceNotePlayer {
  Stream<VoiceNotePlayback> get playback;

  /// Loads [filePath] and returns its length when known.
  Future<Duration?> load(String filePath);

  Future<void> play();

  Future<void> pause();

  Future<void> stop();
}
