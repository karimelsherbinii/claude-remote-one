// ignore_for_file: avoid_print
// Run on a Mac with the hub up:
//   flutter test integration_test/hub_voice_playback_test.dart -d macos --dart-define=HUB_TOKEN=...
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';

/// Plays a reply made by the hub's Azure voice, the same way the call does,
/// and reports how long playback really took.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('hub voice plays to the end', (tester) async {
    const token = String.fromEnvironment('HUB_TOKEN');
    final client = HttpClient();
    final request = await client.postUrl(
      Uri.parse('http://127.0.0.1:8787/api/speech'),
    );
    request.headers
      ..set('Authorization', 'Bearer $token')
      ..contentType = ContentType.json;
    request.write(
      '{"text":"تجربة صوت من الهاب. لو سامعني يبقى التشغيل شغال."}',
    );
    final response = await request.close();
    final bytes = await response.fold<List<int>>(
      [],
      (all, chunk) => all..addAll(chunk),
    );
    print('[probe] status=${response.statusCode} bytes=${bytes.length}');

    final directory = await getTemporaryDirectory();
    await directory.create(recursive: true);
    final file = File('${directory.path}/probe.mp3');
    await file.writeAsBytes(bytes, flush: true);
    final player = AudioPlayer();
    player.playbackEventStream.listen(
      (event) => print('[probe] event state=${event.processingState}'),
      onError: (Object error) => print('[probe] stream error $error'),
    );
    final duration = await player.setFilePath(file.path);
    print('[probe] duration=$duration');
    final watch = Stopwatch()..start();
    try {
      await player.play();
    } catch (error) {
      print('[probe] play error $error');
    }
    print('[probe] play returned after ${watch.elapsedMilliseconds} ms');
    expect(response.statusCode, 200);
    expect(
      watch.elapsed.inMilliseconds,
      greaterThan(duration!.inMilliseconds * 0.8),
      reason: 'play() returned before the reply was heard',
    );
    await player.dispose();
  });
}
