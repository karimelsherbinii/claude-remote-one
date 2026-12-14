import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:injectable/injectable.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../core/network/hub_api_client.dart';
import '../../../../core/utils/diagnostics_log.dart';
import 'device_speech_output_data_source.dart';

/// Natural Egyptian Arabic speech made by the hub (Azure), played on the device.
/// Throws when the hub has no speech service, so the caller can fall back.
@lazySingleton
class HubSpeechOutputDataSource implements SpeechOutputDataSource {
  final HubApiClient _hubApiClient;
  final AudioPlayer _audioPlayer;

  HubSpeechOutputDataSource(this._hubApiClient, this._audioPlayer);

  /// Audio being made ahead of its turn, by text (see [prepare]).
  final Map<String, Future<Uint8List>> _prepared = {};
  int _clipNumber = 0;
  static const int _mostPrepared = 8;

  @override
  void prepare(String text) {
    if (_prepared.containsKey(text)) return;
    if (_prepared.length >= _mostPrepared) {
      _prepared.remove(_prepared.keys.first);
    }
    final audio = _fetch(text);
    // A failed prepare is dropped; speak() will simply ask again.
    audio.catchError((Object _) {
      _prepared.remove(text);
      return Uint8List(0);
    });
    _prepared[text] = audio;
  }

  Future<Uint8List> _fetch(String text) =>
      _hubApiClient.postForBytes('/api/speech', {'text': text});

  @override
  Future<void> speak(String text) async {
    final prepared = _prepared.remove(text);
    var audio = prepared == null ? Uint8List(0) : await prepared;
    if (audio.isEmpty) audio = await _fetch(text);
    DiagnosticsLog.write('speech-out', 'hub audio ${audio.length} bytes');
    // macOS hands out a cache folder that may not exist yet.
    final directory = await getTemporaryDirectory();
    await directory.create(recursive: true);
    final file = File(
      '${directory.path}/manager-reply-${_clipNumber++ % 4}.mp3',
    );
    await file.writeAsBytes(audio, flush: true);
    final duration = await _audioPlayer.setFilePath(file.path);
    // just_audio keeps `playing` true after a clip ends, so a later play()
    // would return at once and the microphone would open while the manager
    // is still talking. Wait for the clip to really end (or be stopped),
    // then stop the player so the next reply starts from a clean state.
    final ended = _audioPlayer.processingStateStream.firstWhere(
      (state) =>
          state == ProcessingState.completed || state == ProcessingState.idle,
    );
    unawaited(_audioPlayer.play());
    try {
      await ended.timeout((duration ?? _longestReply) + _playbackGrace);
    } on TimeoutException {
      DiagnosticsLog.write('speech-out', 'playback never reported its end');
    } finally {
      await _audioPlayer.stop();
    }
  }

  /// Used when the clip's length is unknown.
  static const Duration _longestReply = Duration(minutes: 1);

  /// Extra time past the clip's length before giving up on its end event.
  static const Duration _playbackGrace = Duration(seconds: 5);

  @override
  Future<void> stopSpeaking() => _audioPlayer.stop();
}
