import 'dart:io';

import 'package:flutter_tts/flutter_tts.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/utils/diagnostics_log.dart';

/// Text-to-speech with the device's own voices. Free and offline.
abstract interface class SpeechOutputDataSource {
  Future<void> speak(String text);

  /// Starts making [text]'s audio ahead of [speak], where that helps.
  void prepare(String text);

  Future<void> stopSpeaking();
}

/// The device's own voices: always available, but robotic in Arabic.
@lazySingleton
class DeviceSpeechOutputDataSource implements SpeechOutputDataSource {
  static const List<String> _preferredLanguages = ['ar-EG', 'ar-SA', 'ar'];

  final FlutterTts _flutterTts;
  bool _isConfigured = false;

  DeviceSpeechOutputDataSource(this._flutterTts);

  @override
  Future<void> speak(String text) async {
    await _configureOnce();
    DiagnosticsLog.write('speech-out', 'speak ${text.length} chars');
    final result = await _flutterTts.speak(text);
    DiagnosticsLog.write('speech-out', 'speak result=$result');
    if (result != 1 && result != true) {
      throw const SpeechUnavailableException('Text-to-speech failed');
    }
  }

  /// The device voice speaks at once; nothing to prepare.
  @override
  void prepare(String text) {}

  @override
  Future<void> stopSpeaking() async => _flutterTts.stop();

  Future<void> _configureOnce() async {
    if (_isConfigured) return;
    await _flutterTts.awaitSpeakCompletion(true);
    if (Platform.isIOS) {
      // Speaker and microphone share one audio session during a call.
      await _flutterTts.setSharedInstance(true);
      await _flutterTts.setIosAudioCategory(
        IosTextToSpeechAudioCategory.playAndRecord,
        [
          IosTextToSpeechAudioCategoryOptions.defaultToSpeaker,
          IosTextToSpeechAudioCategoryOptions.allowBluetooth,
          IosTextToSpeechAudioCategoryOptions.allowBluetoothA2DP,
        ],
        IosTextToSpeechAudioMode.defaultMode,
      );
    }
    for (final language in _preferredLanguages) {
      if (await _flutterTts.isLanguageAvailable(language) == true) {
        await _flutterTts.setLanguage(language);
        DiagnosticsLog.write('speech-out', 'language=$language');
        break;
      }
    }
    _isConfigured = true;
  }
}
