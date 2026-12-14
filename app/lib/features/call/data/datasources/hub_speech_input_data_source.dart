import 'dart:async';
import 'dart:typed_data';

import 'package:injectable/injectable.dart';
import 'package:record/record.dart';

import '../../../../core/audio/wav_file_builder.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/network/hub_api_client.dart';
import '../../../../core/utils/diagnostics_log.dart';
import '../../domain/entities/speech_input_event.dart';
import 'device_speech_input_data_source.dart';
import 'live_transcription_connection.dart';
import 'spoken_sentence_detector.dart';

/// Records one spoken sentence on the device and has the hub turn it into
/// text with Azure's Egyptian Arabic recognizer, which understands Egyptian
/// speech far better than the recognizers built into the devices.
///
/// The audio is streamed to the hub while the owner speaks, so the text is ready
/// a fraction of a second after they stop; if that live path fails, the
/// recording is sent as one file instead.
@lazySingleton
class HubSpeechInputDataSource implements SpeechInputDataSource {
  static const int _sampleRate = 16000;

  /// The microphone must deliver audio within this time, or the turn is
  /// treated as one that never started.
  static const Duration _firstAudioTimeout = Duration(seconds: 3);

  /// How long the owner must be quiet for the sentence to count as finished.
  static const Duration _endOfSentencePause = Duration(milliseconds: 800);

  final AudioRecorder _recorder;
  final HubApiClient _hubApiClient;
  StreamSubscription<Uint8List>? _audioSubscription;
  StreamController<SpeechInputEvent>? _turn;

  HubSpeechInputDataSource(this._recorder, this._hubApiClient);

  @override
  Stream<SpeechInputEvent> listenForOneSentence() {
    final turn = StreamController<SpeechInputEvent>();
    _turn = turn;
    _record(turn).catchError((Object error) {
      DiagnosticsLog.write('speech-in', 'hub turn failed: $error');
      _finish(turn, error: error);
    });
    return turn.stream;
  }

  @override
  Future<void> stopListening() async {
    final turn = _turn;
    await _stopRecording();
    if (turn != null) _finish(turn);
  }

  Future<void> _record(StreamController<SpeechInputEvent> turn) async {
    if (!await _recorder.hasPermission()) {
      throw const PermissionDeniedException();
    }
    await _stopRecording();
    final detector = SpokenSentenceDetector(
      sampleRate: _sampleRate,
      endOfSentencePause: _endOfSentencePause,
    );
    final live = LiveTranscriptionConnection.open(
      _hubApiClient,
      onPartial: (text) => _emit(turn, SpeechPartialResult(text)),
    );
    var sentToLive = false;
    final sentenceOver = Completer<SentenceDetectorDecision>();
    final audio = await _recorder.startStream(
      const RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: _sampleRate,
        numChannels: 1,
        // Nothing plays while recording (the call takes turns), and macOS
        // echo cancellation also removes quiet voices, so it stays off.
        echoCancel: false,
        autoGain: false,
      ),
    );
    DiagnosticsLog.write('speech-in', 'recording for the hub');
    final firstAudioTimer = Timer(_firstAudioTimeout, () {
      if (!sentenceOver.isCompleted) sentenceOver.completeError('no audio');
    });
    _audioSubscription = audio.listen((chunk) {
      firstAudioTimer.cancel();
      if (sentenceOver.isCompleted) return;
      final decision = detector.addChunk(chunk);
      _emit(turn, SpeechSoundLevel(detector.lastLevel));
      if (detector.speechStarted) {
        // First the audio kept from just before they started, then live.
        live.sendAudio(sentToLive ? chunk : detector.sentenceAudio);
        sentToLive = true;
      }
      if (decision != SentenceDetectorDecision.keepListening) {
        sentenceOver.complete(decision);
      }
    });

    final SentenceDetectorDecision decision;
    try {
      decision = await sentenceOver.future;
    } catch (_) {
      DiagnosticsLog.write('speech-in', 'microphone delivered no audio');
      live.close();
      await _stopRecording();
      _emit(turn, const SpeechTurnFailedToStart());
      return _finish(turn);
    }
    await _stopRecording();
    DiagnosticsLog.write(
      'speech-in',
      '${decision.name}: room ${detector.backgroundNoiseDecibels.round()} dB, '
          'loudest ${detector.loudestDecibels.round()} dB',
    );
    if (decision == SentenceDetectorDecision.nothingSaid) {
      live.close();
      _emit(turn, const SpeechEndedWithoutWords());
      return _finish(turn);
    }
    _emit(turn, const SpeechSoundLevel(0));
    final watch = Stopwatch()..start();
    final liveText = await live.finish();
    DiagnosticsLog.write(
      'speech-in',
      liveText == null
          ? 'live recognition unavailable, sending the recording'
          : 'live heard "$liveText" ${watch.elapsedMilliseconds} ms after the end',
    );
    final text = liveText ?? await _transcribe(detector.sentenceAudio);
    _emit(
      turn,
      text.isEmpty ? const SpeechNotUnderstood() : SpeechFinalResult(text),
    );
    _finish(turn);
  }

  Future<String> _transcribe(Uint8List samples) async {
    final wav = WavFileBuilder.fromPcm16(
      samples: samples,
      sampleRate: _sampleRate,
    );
    final watch = Stopwatch()..start();
    final answer = await _hubApiClient.postBytesForJson(
      '/api/transcribe',
      wav,
      contentType: 'audio/wav',
    );
    final text = (answer['text'] as String? ?? '').trim();
    DiagnosticsLog.write(
      'speech-in',
      'hub heard "$text" (${samples.length ~/ (_sampleRate * 2)}s audio, '
          '${watch.elapsedMilliseconds} ms)',
    );
    return text;
  }

  Future<void> _stopRecording() async {
    await _audioSubscription?.cancel();
    _audioSubscription = null;
    if (await _recorder.isRecording()) await _recorder.stop();
  }

  void _emit(StreamController<SpeechInputEvent> turn, SpeechInputEvent event) {
    if (!turn.isClosed) turn.add(event);
  }

  void _finish(StreamController<SpeechInputEvent> turn, {Object? error}) {
    if (turn.isClosed) return;
    if (error != null) turn.addError(error);
    turn.close();
    if (identical(_turn, turn)) _turn = null;
  }
}
