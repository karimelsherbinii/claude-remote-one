import 'dart:math' as math;
import 'dart:typed_data';

/// What the detector decided after one chunk of microphone audio.
enum SentenceDetectorDecision {
  /// Keep listening.
  keepListening,

  /// The owner spoke and has now been quiet long enough: the sentence is over.
  sentenceEnded,

  /// Nobody spoke for the whole waiting time.
  nothingSaid,
}

/// Finds one spoken sentence in a stream of 16-bit mono PCM audio by loudness:
/// it starts when the voice rises clearly above the room's background noise and
/// ends after a short quiet pause. Keeps a little audio from before the voice
/// started so the first syllable is never cut.
class SpokenSentenceDetector {
  final int sampleRate;
  final Duration endOfSentencePause;
  final Duration longestWaitForSpeech;
  final Duration longestSentence;
  final Duration audioKeptBeforeSpeech;

  /// How far above the background noise counts as a voice (decibels).
  static const double _voiceAboveNoise = 12;

  /// Quieter than this is never a voice, however silent the room (dBFS).
  static const double _quietestVoice = -50;

  /// Loud audio must last this long to count as speech, not a click.
  static const Duration _shortestSpeech = Duration(milliseconds: 200);

  /// Below this a chunk is digital silence, not a real room (dBFS).
  static const double _digitalSilence = -90;

  /// Decibel range shown by the orb: this level and below is silence.
  static const double _silentLevel = -60;

  final BytesBuilder _sentence = BytesBuilder(copy: false);
  final List<Uint8List> _audioBeforeSpeech = [];
  int _audioBeforeSpeechBytes = 0;
  double _backgroundNoise = _silentLevel;
  bool _backgroundNoiseKnown = false;
  Duration _elapsed = Duration.zero;
  Duration _loudFor = Duration.zero;
  Duration _quietFor = Duration.zero;
  Duration _speechLength = Duration.zero;
  bool _speechStarted = false;
  double _lastLevel = 0;
  double _loudest = _silentLevel * 2;

  SpokenSentenceDetector({
    this.sampleRate = 16000,
    this.endOfSentencePause = const Duration(milliseconds: 1000),
    this.longestWaitForSpeech = const Duration(seconds: 15),
    this.longestSentence = const Duration(seconds: 30),
    this.audioKeptBeforeSpeech = const Duration(milliseconds: 400),
  });

  bool get speechStarted => _speechStarted;

  /// For diagnostics: the room's noise and the loudest chunk heard (dBFS).
  double get backgroundNoiseDecibels => _backgroundNoise;
  double get loudestDecibels => _loudest;

  /// Loudness of the last chunk, 0 (silent) to 1 (loud). Drives the orb.
  double get lastLevel => _lastLevel;

  /// The sentence so far, including the audio kept from just before it.
  Uint8List get sentenceAudio => _sentence.toBytes();

  SentenceDetectorDecision addChunk(Uint8List chunk) {
    final chunkLength = _durationOf(chunk.length);
    _elapsed += chunkLength;
    final decibels = _decibelsOf(chunk);
    if (decibels > _loudest) _loudest = decibels;
    _lastLevel = ((decibels - _silentLevel) / -_silentLevel).clamp(0, 1);
    final isVoice =
        decibels >
        math.max(_backgroundNoise + _voiceAboveNoise, _quietestVoice);

    if (!_speechStarted) {
      // The microphone sends pure digital silence while it warms up; that is
      // not the room's noise.
      if (decibels > _digitalSilence) _learnBackgroundNoise(decibels, isVoice);
      _keepBeforeSpeech(chunk);
      _loudFor = isVoice ? _loudFor + chunkLength : Duration.zero;
      if (_loudFor >= _shortestSpeech) {
        _speechStarted = true;
        for (final kept in _audioBeforeSpeech) {
          _sentence.add(kept);
        }
        _audioBeforeSpeech.clear();
        _speechLength = _durationOf(_sentence.length);
        return SentenceDetectorDecision.keepListening;
      }
      return _elapsed >= longestWaitForSpeech
          ? SentenceDetectorDecision.nothingSaid
          : SentenceDetectorDecision.keepListening;
    }

    _sentence.add(chunk);
    _speechLength += chunkLength;
    _quietFor = isVoice ? Duration.zero : _quietFor + chunkLength;
    if (_quietFor >= endOfSentencePause || _speechLength >= longestSentence) {
      return SentenceDetectorDecision.sentenceEnded;
    }
    return SentenceDetectorDecision.keepListening;
  }

  /// Tracks the room's background noise: follows it down at once, up slowly,
  /// and never learns from a voice.
  void _learnBackgroundNoise(double decibels, bool isVoice) {
    if (!_backgroundNoiseKnown || decibels < _backgroundNoise) {
      _backgroundNoise = decibels;
      _backgroundNoiseKnown = true;
    } else if (!isVoice) {
      _backgroundNoise += (decibels - _backgroundNoise) * 0.05;
    }
  }

  void _keepBeforeSpeech(Uint8List chunk) {
    _audioBeforeSpeech.add(chunk);
    _audioBeforeSpeechBytes += chunk.length;
    final limit = _bytesFor(audioKeptBeforeSpeech);
    while (_audioBeforeSpeech.length > 1 &&
        _audioBeforeSpeechBytes - _audioBeforeSpeech.first.length >= limit) {
      _audioBeforeSpeechBytes -= _audioBeforeSpeech.removeAt(0).length;
    }
  }

  static double _decibelsOf(Uint8List chunk) {
    final samples = chunk.length ~/ 2;
    if (samples == 0) return _silentLevel;
    final data = ByteData.sublistView(chunk);
    var sumOfSquares = 0.0;
    for (var index = 0; index < samples; index++) {
      final sample = data.getInt16(index * 2, Endian.little);
      sumOfSquares += sample * sample;
    }
    final rootMeanSquare = math.sqrt(sumOfSquares / samples) / 32768;
    if (rootMeanSquare <= 0) return _silentLevel * 2;
    return 20 * math.log(rootMeanSquare) / math.ln10;
  }

  Duration _durationOf(int bytes) =>
      Duration(microseconds: bytes * 1000000 ~/ (sampleRate * 2));

  int _bytesFor(Duration duration) =>
      duration.inMicroseconds * sampleRate * 2 ~/ 1000000;
}
