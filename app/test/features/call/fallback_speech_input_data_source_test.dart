import 'package:command_center/core/error/exceptions.dart';
import 'package:command_center/features/call/data/datasources/device_speech_input_data_source.dart';
import 'package:command_center/features/call/data/datasources/fallback_speech_input_data_source.dart';
import 'package:command_center/features/call/data/datasources/hub_speech_input_data_source.dart';
import 'package:command_center/features/call/domain/entities/speech_input_event.dart';
import 'package:flutter_test/flutter_test.dart';

class ScriptedHubRecognizer implements HubSpeechInputDataSource {
  final Object? failure;
  int turns = 0;

  ScriptedHubRecognizer({this.failure});

  @override
  Stream<SpeechInputEvent> listenForOneSentence() async* {
    turns++;
    yield const SpeechSoundLevel(0.4);
    if (failure != null) throw failure!;
    yield const SpeechFinalResult('عامل ايه');
  }

  @override
  Future<void> stopListening() async {}
}

class ScriptedDeviceRecognizer implements DeviceSpeechInputDataSource {
  int turns = 0;

  @override
  Stream<SpeechInputEvent> listenForOneSentence() async* {
    turns++;
    yield const SpeechFinalResult('من الجهاز');
  }

  @override
  Future<void> stopListening() async {}
}

void main() {
  test('hears through the hub when it works', () async {
    final hub = ScriptedHubRecognizer();
    final device = ScriptedDeviceRecognizer();
    final events = await FallbackSpeechInputDataSource(
      hub,
      device,
    ).listenForOneSentence().toList();
    expect(events.last, const SpeechFinalResult('عامل ايه'));
    expect(device.turns, 0);
  });

  test(
    'retries the turn, then uses the device when the hub cannot transcribe',
    () async {
      final hub = ScriptedHubRecognizer(
        failure: const ServerException(message: 'down', statusCode: 502),
      );
      final device = ScriptedDeviceRecognizer();
      final recognizer = FallbackSpeechInputDataSource(hub, device);

      final firstTurn = await recognizer.listenForOneSentence().toList();
      expect(firstTurn.last, const SpeechTurnFailedToStart());

      final secondTurn = await recognizer.listenForOneSentence().toList();
      expect(secondTurn, [const SpeechFinalResult('من الجهاز')]);
      expect(hub.turns, 1);
    },
  );

  test('falls back when the hub is unreachable', () async {
    final hub = ScriptedHubRecognizer(
      failure: const NetworkException('offline'),
    );
    final device = ScriptedDeviceRecognizer();
    final recognizer = FallbackSpeechInputDataSource(hub, device);
    await recognizer.listenForOneSentence().toList();
    await recognizer.listenForOneSentence().toList();
    expect(device.turns, 1);
  });

  test('a missing microphone permission is not hidden', () {
    final hub = ScriptedHubRecognizer(
      failure: const PermissionDeniedException(),
    );
    expect(
      FallbackSpeechInputDataSource(
        hub,
        ScriptedDeviceRecognizer(),
      ).listenForOneSentence().toList(),
      throwsA(isA<PermissionDeniedException>()),
    );
  });
}
