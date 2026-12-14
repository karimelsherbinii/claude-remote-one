import 'dart:math' as math;
import 'dart:typed_data';

import 'package:command_center/features/call/data/datasources/spoken_sentence_detector.dart';
import 'package:flutter_test/flutter_test.dart';

/// 100 ms of a 200 Hz tone at [amplitude] (0..1) as 16 kHz 16-bit mono PCM.
Uint8List chunkOf(double amplitude) {
  const samples = 1600;
  final data = ByteData(samples * 2);
  for (var index = 0; index < samples; index++) {
    final value =
        amplitude * 32767 * math.sin(2 * math.pi * 200 * index / 16000);
    data.setInt16(index * 2, value.round(), Endian.little);
  }
  return data.buffer.asUint8List();
}

final Uint8List roomNoise = chunkOf(0.002); // about -57 dBFS
final Uint8List voice = chunkOf(0.2); // about -17 dBFS

List<SentenceDetectorDecision> feed(
  SpokenSentenceDetector detector,
  Uint8List chunk,
  int count,
) => [for (var index = 0; index < count; index++) detector.addChunk(chunk)];

void main() {
  test('a sentence ends after a one-second pause', () {
    final detector = SpokenSentenceDetector();
    feed(detector, roomNoise, 10);
    feed(detector, voice, 15);
    expect(detector.speechStarted, isTrue);
    final afterVoice = feed(detector, roomNoise, 10);
    expect(afterVoice.last, SentenceDetectorDecision.sentenceEnded);
    expect(
      afterVoice.take(9),
      everyElement(SentenceDetectorDecision.keepListening),
    );
  });

  test('a short pause inside a sentence does not end it', () {
    final detector = SpokenSentenceDetector();
    feed(detector, roomNoise, 5);
    feed(detector, voice, 10);
    final pause = feed(detector, roomNoise, 6);
    expect(pause, everyElement(SentenceDetectorDecision.keepListening));
    feed(detector, voice, 5);
    expect(detector.speechStarted, isTrue);
  });

  test('keeps the audio from just before the voice started', () {
    final detector = SpokenSentenceDetector();
    feed(detector, roomNoise, 20);
    feed(detector, voice, 2);
    // 400 ms kept before speech plus the voice chunks themselves.
    final keptMilliseconds = detector.sentenceAudio.length ~/ 32;
    expect(keptMilliseconds, inInclusiveRange(400, 600));
  });

  test('digital silence while the microphone warms up is not the room', () {
    final detector = SpokenSentenceDetector();
    feed(detector, Uint8List(3200), 3);
    feed(detector, roomNoise, 10);
    expect(detector.speechStarted, isFalse);
  });

  test('a click is not speech', () {
    final detector = SpokenSentenceDetector();
    feed(detector, roomNoise, 5);
    detector.addChunk(voice);
    feed(detector, roomNoise, 5);
    expect(detector.speechStarted, isFalse);
  });

  test('reports nothing said after the waiting time', () {
    final detector = SpokenSentenceDetector(
      longestWaitForSpeech: const Duration(seconds: 2),
    );
    final decisions = feed(detector, roomNoise, 20);
    expect(decisions.last, SentenceDetectorDecision.nothingSaid);
    expect(detector.speechStarted, isFalse);
  });

  test('cuts a sentence that never pauses at the longest length', () {
    final detector = SpokenSentenceDetector(
      longestSentence: const Duration(seconds: 3),
    );
    feed(detector, roomNoise, 3);
    final decisions = feed(detector, voice, 40);
    expect(decisions, contains(SentenceDetectorDecision.sentenceEnded));
  });

  test('loudness for the orb rises with the voice', () {
    final detector = SpokenSentenceDetector();
    detector.addChunk(roomNoise);
    final quiet = detector.lastLevel;
    detector.addChunk(voice);
    expect(detector.lastLevel, greaterThan(quiet + 0.3));
  });
}
