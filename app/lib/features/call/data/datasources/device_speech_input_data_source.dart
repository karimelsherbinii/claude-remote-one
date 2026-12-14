import 'dart:async';
import 'dart:io';

import 'package:injectable/injectable.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/utils/diagnostics_log.dart';
import '../../domain/entities/speech_input_event.dart';

/// Hears one spoken sentence at a time and turns it into text.
abstract interface class SpeechInputDataSource {
  Stream<SpeechInputEvent> listenForOneSentence();

  Future<void> stopListening();
}

/// Speech-to-text on the device itself (Apple Speech / Android recognizer).
/// Free and always there, but weak on Egyptian Arabic (macOS has no Egyptian
/// model), so it is the fallback when the hub cannot transcribe.
@lazySingleton
class DeviceSpeechInputDataSource implements SpeechInputDataSource {
  /// Egyptian Arabic first, then any Arabic, then the device default.
  static const List<String> _preferredLocales = ['ar_EG', 'ar_SA', 'ar'];
  static const Duration _sentencePause = Duration(seconds: 2);
  static const Duration _longestSentence = Duration(seconds: 60);

  /// A turn that produces nothing for this long is treated as silence, so a
  /// recognizer that stalls can never freeze the call.
  static const Duration _stalledTurnTimeout = Duration(seconds: 70);

  /// The recognizer must report it is listening within this time, or the
  /// turn is treated as an instant failure (seen when no audio reaches it).
  static const Duration _startupTimeout = Duration(seconds: 5);

  final SpeechToText _speechToText;
  String? _localeId;
  StreamController<SpeechInputEvent>? _turn;
  Timer? _stalledTurnTimer;
  Timer? _startupTimer;
  DateTime? _listeningSince;

  /// Apple keeps re-sending the same partial text, which keeps the plugin's
  /// own pause timer from firing. We end the sentence ourselves once the
  /// words stop changing for this long.
  static const Duration _endOfSentenceSilence = Duration(milliseconds: 1500);
  Timer? _endOfSentenceTimer;
  String _lastPartialWords = '';

  /// A turn that listened for less than this did not really listen.
  static const Duration _shortestRealTurn = Duration(seconds: 1);

  DeviceSpeechInputDataSource(this._speechToText);

  @override
  Stream<SpeechInputEvent> listenForOneSentence() {
    final turn = StreamController<SpeechInputEvent>();
    _turn = turn;
    _startTurn(turn).catchError((Object error) {
      DiagnosticsLog.write('speech-in', 'start failed: $error');
      _endTurn(turn, error: error);
    });
    return turn.stream;
  }

  @override
  Future<void> stopListening() async {
    if (_speechToText.isListening) await _speechToText.stop();
  }

  Future<void> _startTurn(StreamController<SpeechInputEvent> turn) async {
    await _initializeOnce();
    // A session left over from an earlier turn would make this listen fail.
    if (_speechToText.isListening) await _speechToText.cancel();
    _stalledTurnTimer?.cancel();
    _stalledTurnTimer = Timer(
      _stalledTurnTimeout,
      () => _endTurnWithoutWords(turn),
    );
    _startupTimer?.cancel();
    _listeningSince = null;
    _lastPartialWords = '';
    _endOfSentenceTimer?.cancel();
    _startupTimer = Timer(_startupTimeout, () => _endTurnWithoutWords(turn));
    await _speechToText.listen(
      onResult: (result) => _onResult(turn, result),
      onSoundLevelChange: (level) =>
          _emit(turn, SpeechSoundLevel(_normalizedLevel(level))),
      listenOptions: SpeechListenOptions(
        localeId: _localeId,
        partialResults: true,
        cancelOnError: true,
        listenMode: ListenMode.confirmation,
        pauseFor: _sentencePause,
        listenFor: _longestSentence,
      ),
    );
  }

  Future<void> _initializeOnce() async {
    if (_speechToText.isAvailable) return;
    final available = await _speechToText.initialize(
      onError: _onError,
      onStatus: _onStatus,
    );
    DiagnosticsLog.write('speech-in', 'initialize available=$available');
    if (!available) {
      final hasPermission = await _speechToText.hasPermission;
      throw hasPermission
          ? const SpeechUnavailableException(
              'Speech recognition is not available',
            )
          : const PermissionDeniedException();
    }
    _localeId = await _pickLocale();
    DiagnosticsLog.write('speech-in', 'locale=$_localeId');
  }

  Future<String?> _pickLocale() async {
    final installed = (await _speechToText.locales())
        .map((locale) => locale.localeId)
        .toList();
    String normalize(String id) => id.replaceAll('-', '_').toLowerCase();
    for (final preferred in _preferredLocales) {
      for (final id in installed) {
        if (normalize(id).startsWith(normalize(preferred))) return id;
      }
    }
    return null;
  }

  void _onResult(
    StreamController<SpeechInputEvent> turn,
    SpeechRecognitionResult result,
  ) {
    DiagnosticsLog.write(
      'speech-in',
      'result final=${result.finalResult} words="${result.recognizedWords}"',
    );
    if (!result.finalResult) {
      _emit(turn, SpeechPartialResult(result.recognizedWords));
      _restartEndOfSentenceTimer(result.recognizedWords);
      return;
    }
    final text = result.recognizedWords.trim();
    _emit(
      turn,
      text.isEmpty ? const SpeechEndedWithoutWords() : SpeechFinalResult(text),
    );
    _endTurn(turn);
  }

  void _onStatus(String status) {
    DiagnosticsLog.write('speech-in', 'status=$status');
    final turn = _turn;
    if (turn == null) return;
    if (status == SpeechToText.listeningStatus) {
      _startupTimer?.cancel();
      _listeningSince = DateTime.now();
    }
    // Done without a final result means nothing was said.
    if (status == SpeechToText.doneStatus) _endTurnWithoutWords(turn);
  }

  /// Every error ends the turn. Passing ones (no match, timeout, Apple's
  /// "Retry") count as silence so the call listens again; only permanent
  /// ones stop the call.
  void _onError(SpeechRecognitionError error) {
    DiagnosticsLog.write(
      'speech-in',
      'error=${error.errorMsg} permanent=${error.permanent}',
    );
    final turn = _turn;
    if (turn == null) return;
    if (error.permanent) {
      _endTurn(turn, error: SpeechUnavailableException(error.errorMsg));
      return;
    }
    _endTurnWithoutWords(turn);
  }

  /// Tells real silence apart from a recognizer that never really listened.
  void _endTurnWithoutWords(StreamController<SpeechInputEvent> turn) {
    final listeningSince = _listeningSince;
    final reallyListened =
        listeningSince != null &&
        DateTime.now().difference(listeningSince) >= _shortestRealTurn;
    _emit(
      turn,
      reallyListened
          ? const SpeechEndedWithoutWords()
          : const SpeechTurnFailedToStart(),
    );
    _endTurn(turn);
  }

  /// Stopping makes the recognizer deliver the final result for what it has.
  void _restartEndOfSentenceTimer(String words) {
    if (words.trim().isEmpty || words == _lastPartialWords) return;
    _lastPartialWords = words;
    _endOfSentenceTimer?.cancel();
    _endOfSentenceTimer = Timer(_endOfSentenceSilence, () {
      if (_turn != null && _speechToText.isListening) _speechToText.stop();
    });
  }

  void _emit(StreamController<SpeechInputEvent> turn, SpeechInputEvent event) {
    if (!turn.isClosed) turn.add(event);
  }

  void _endTurn(StreamController<SpeechInputEvent> turn, {Object? error}) {
    if (turn.isClosed) return;
    if (identical(_turn, turn)) {
      _stalledTurnTimer?.cancel();
      _startupTimer?.cancel();
      _endOfSentenceTimer?.cancel();
    }
    if (error != null) turn.addError(error);
    turn.close();
    if (identical(_turn, turn)) _turn = null;
  }

  /// Platforms report loudness on different scales; bring it to 0..1.
  static double _normalizedLevel(double level) {
    final normalized = Platform.isAndroid
        ? (level + 2) / 12
        : (level + 50) / 50;
    return normalized.clamp(0, 1).toDouble();
  }
}
