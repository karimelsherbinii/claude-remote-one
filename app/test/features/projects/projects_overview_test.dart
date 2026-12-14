import 'package:command_center/features/call/presentation/extensions/speech_voice_label.dart';
import 'package:command_center/features/projects/domain/entities/project.dart';
import 'package:command_center/features/projects/domain/entities/project_session.dart';
import 'package:command_center/features/projects/domain/entities/session_live_status.dart';
import 'package:command_center/features/projects/presentation/cubit/projects_state.dart';
import 'package:flutter_test/flutter_test.dart';

ProjectSession _session(String id, SessionLiveStatus status, DateTime at) =>
    ProjectSession(
      id: id,
      title: 'session $id',
      branch: null,
      lastActivity: at,
      liveStatus: status,
    );

void main() {
  final now = DateTime(2026, 11, 21, 15);
  final booking = Project(
    name: 'Booking App',
    rootPath: null,
    lastActivity: now.subtract(const Duration(minutes: 18)),
    sessions: [
      _session('a', SessionLiveStatus.busy, now),
      _session('b', SessionLiveStatus.waiting, now),
    ],
  );
  final notes = Project(
    name: 'notes-app',
    rootPath: null,
    lastActivity: now.subtract(const Duration(days: 2)),
    sessions: [_session('c', SessionLiveStatus.offline, now)],
  );

  test('a project shows its most urgent session status', () {
    expect(booking.liveStatus, SessionLiveStatus.waiting);
    expect(booking.leadSession?.id, 'b');
    expect(notes.liveStatus, SessionLiveStatus.offline);
  });

  test('overview counts running, waiting and moved-today', () {
    final state = ProjectsLoaded([booking, notes]);

    expect(state.runningSessionCount, 2);
    expect(state.waitingSessions.single.session.id, 'b');
    expect(state.countMovedToday(now), 1);
  });

  test('names the hub voice in short', () {
    expect(
      SpeechVoiceLabel.describe('elevenlabs:eleven_flash_v2_5'),
      'ElevenLabs',
    );
    expect(
      SpeechVoiceLabel.describe('azure:ar-EG-ShakirNeural'),
      'Azure · Shakir',
    );
    expect(
      SpeechVoiceLabel.describe('azure:ar-EG-Hoda:DragonLatestNeural'),
      'Azure · Hoda',
    );
    expect(SpeechVoiceLabel.describe(null), 'صوت الجهاز');
  });
}
