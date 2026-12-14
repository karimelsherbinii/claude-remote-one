import 'dart:io';

import 'package:command_center/core/error/exceptions.dart';
import 'package:command_center/features/call/data/datasources/device_speech_output_data_source.dart';
import 'package:command_center/features/call/data/datasources/fallback_speech_output_data_source.dart';
import 'package:command_center/features/call/data/datasources/hub_speech_output_data_source.dart';
import 'package:flutter_test/flutter_test.dart';

class ScriptedHubVoice implements HubSpeechOutputDataSource {
  final Object? failure;
  final List<String> spoken = [];

  ScriptedHubVoice({this.failure});

  @override
  Future<void> speak(String text) async {
    if (failure != null) throw failure!;
    spoken.add(text);
  }

  @override
  void prepare(String text) {}

  @override
  Future<void> stopSpeaking() async {}
}

class RecordingDeviceVoice implements DeviceSpeechOutputDataSource {
  final List<String> spoken = [];

  @override
  Future<void> speak(String text) async => spoken.add(text);

  @override
  void prepare(String text) {}

  @override
  Future<void> stopSpeaking() async {}
}

void main() {
  test('uses the hub Egyptian voice when it works', () async {
    final hub = ScriptedHubVoice();
    final device = RecordingDeviceVoice();
    await FallbackSpeechOutputDataSource(hub, device).speak('تمام');
    expect(hub.spoken, ['تمام']);
    expect(device.spoken, isEmpty);
  });

  test(
    'falls back to the device voice while Azure is not set up (503)',
    () async {
      final device = RecordingDeviceVoice();
      final hub = ScriptedHubVoice(
        failure: const ServerException(
          message: 'not configured',
          statusCode: 503,
        ),
      );
      await FallbackSpeechOutputDataSource(hub, device).speak('تمام');
      expect(device.spoken, ['تمام']);
    },
  );

  test('falls back to the device voice when the hub is unreachable', () async {
    final device = RecordingDeviceVoice();
    final hub = ScriptedHubVoice(failure: const NetworkException('offline'));
    await FallbackSpeechOutputDataSource(hub, device).speak('تمام');
    expect(device.spoken, ['تمام']);
  });

  test(
    'falls back to the device voice when the audio cannot be saved',
    () async {
      final device = RecordingDeviceVoice();
      final hub = ScriptedHubVoice(
        failure: const FileSystemException('No such file or directory'),
      );
      await FallbackSpeechOutputDataSource(hub, device).speak('تمام');
      expect(device.spoken, ['تمام']);
    },
  );

  test('does not hide a wrong hub token', () async {
    final hub = ScriptedHubVoice(failure: const UnauthorizedException());
    expect(
      FallbackSpeechOutputDataSource(hub, RecordingDeviceVoice()).speak('تمام'),
      throwsA(isA<UnauthorizedException>()),
    );
  });
}
