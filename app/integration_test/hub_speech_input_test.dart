// ignore_for_file: avoid_print
// Run on a Mac with the hub up, and speak (or play speech) once it prints
// "[probe] listening":
//   flutter test integration_test/hub_speech_input_test.dart -d macos \
//     --dart-define=HUB_ADDRESS=http://127.0.0.1:8787 --dart-define=HUB_TOKEN=...
import 'package:command_center/di/injection.dart';
import 'package:command_center/features/call/data/datasources/hub_speech_input_data_source.dart';
import 'package:command_center/features/call/domain/entities/speech_input_event.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('records one sentence and the hub transcribes it', (
    tester,
  ) async {
    configureDependencies();
    final recognizer = serviceLocator<HubSpeechInputDataSource>();
    print('[probe] listening');
    final watch = Stopwatch()..start();
    final events = await recognizer.listenForOneSentence().toList();
    final levels = events.whereType<SpeechSoundLevel>().length;
    final finalResult = events.whereType<SpeechFinalResult>().firstOrNull;
    print('[probe] level events=$levels');
    final values = events.whereType<SpeechSoundLevel>().map((e) => e.level);
    print(
      '[probe] levels=${values.map((v) => v.toStringAsFixed(2)).join(' ')}',
    );
    print('[probe] last=${events.last} after ${watch.elapsedMilliseconds} ms');
    print('[probe] heard="${finalResult?.text}"');
    expect(levels, greaterThan(10), reason: 'the microphone delivered audio');
    expect(finalResult, isNotNull, reason: 'a sentence was heard');
  });
}
