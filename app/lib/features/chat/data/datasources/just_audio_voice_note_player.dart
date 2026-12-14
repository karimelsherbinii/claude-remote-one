import 'dart:async';

import 'package:injectable/injectable.dart';
import 'package:just_audio/just_audio.dart';

import '../../domain/entities/voice_note_playback.dart';
import '../../domain/repositories/voice_note_player.dart';

/// Voice notes get their own player, so they never touch the call's speaker.
@LazySingleton(as: VoiceNotePlayer)
class JustAudioVoiceNotePlayer implements VoiceNotePlayer {
  final AudioPlayer _audioPlayer = AudioPlayer();

  /// A fresh snapshot whenever the position moves or play state changes.
  @override
  Stream<VoiceNotePlayback> get playback {
    final subscriptions = <StreamSubscription<Object?>>[];
    late final StreamController<VoiceNotePlayback> controller;
    void publish(Object? _) => controller.add(_snapshot());
    controller = StreamController<VoiceNotePlayback>(
      onListen: () => subscriptions
        ..add(_audioPlayer.positionStream.listen(publish))
        ..add(_audioPlayer.playerStateStream.listen(publish)),
      onCancel: () => Future.wait(subscriptions.map((s) => s.cancel())),
    );
    return controller.stream;
  }

  VoiceNotePlayback _snapshot() {
    final hasEnded = _audioPlayer.processingState == ProcessingState.completed;
    return VoiceNotePlayback(
      isPlaying: _audioPlayer.playing && !hasEnded,
      hasEnded: hasEnded,
      position: _audioPlayer.position,
    );
  }

  @override
  Future<Duration?> load(String filePath) => _audioPlayer.setFilePath(filePath);

  @override
  Future<void> play() async {
    // just_audio keeps `playing` true after a note ends; reset before replaying.
    if (_audioPlayer.processingState == ProcessingState.completed) {
      await _audioPlayer.pause();
      await _audioPlayer.seek(Duration.zero);
    }
    // play() completes only when playback stops, so it is not awaited.
    unawaited(_audioPlayer.play());
  }

  @override
  Future<void> pause() => _audioPlayer.pause();

  @override
  Future<void> stop() => _audioPlayer.stop();
}
