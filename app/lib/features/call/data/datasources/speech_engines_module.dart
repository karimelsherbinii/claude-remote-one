import 'package:flutter_tts/flutter_tts.dart';
import 'package:injectable/injectable.dart';
import 'package:just_audio/just_audio.dart';
import 'package:record/record.dart';
import 'package:speech_to_text/speech_to_text.dart';

@module
abstract class SpeechEnginesModule {
  @lazySingleton
  SpeechToText get speechToText => SpeechToText();

  @lazySingleton
  FlutterTts get flutterTts => FlutterTts();

  @lazySingleton
  AudioPlayer get audioPlayer => AudioPlayer();

  @lazySingleton
  AudioRecorder get audioRecorder => AudioRecorder();
}
