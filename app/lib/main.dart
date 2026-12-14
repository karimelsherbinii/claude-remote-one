import 'package:flutter/material.dart';

import 'app/command_center_app.dart';
import 'core/audio/call_audio_session.dart';
import 'di/injection.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  configureDependencies();
  await CallAudioSession.configure();
  runApp(const CommandCenterApp());
}
