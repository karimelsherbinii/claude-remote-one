import 'dart:async';

import 'package:command_center/core/constants/app_strings.dart';
import 'package:command_center/core/error/failures.dart';
import 'package:command_center/features/call/domain/entities/call_phase.dart';
import 'package:command_center/features/call/domain/entities/call_turn.dart';
import 'package:command_center/features/call/domain/entities/speech_input_event.dart';
import 'package:command_center/features/call/domain/repositories/speech_input_repository.dart';
import 'package:command_center/features/call/domain/repositories/speech_output_repository.dart';
import 'package:command_center/features/call/domain/usecases/listen_for_one_sentence.dart';
import 'package:command_center/features/call/domain/usecases/prepare_speech.dart';
import 'package:command_center/features/call/domain/usecases/speak_text.dart';
import 'package:command_center/features/call/domain/usecases/stop_listening.dart';
import 'package:command_center/features/call/domain/usecases/stop_speaking.dart';
import 'package:command_center/features/call/presentation/cubit/call_cubit.dart';
import 'package:command_center/features/chat/domain/entities/manager_event.dart';
import 'package:command_center/features/chat/domain/entities/manager_message.dart';
import 'package:command_center/features/chat/domain/repositories/chat_repository.dart';
import 'package:command_center/features/chat/domain/usecases/send_message_to_manager.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

/// Plays one scripted listening turn per call; after the script, listens forever.
class ScriptedSpeechInput implements SpeechInputRepository {
  final List<List<Either<Failure, SpeechInputEvent>>> turns;
  int listenCount = 0;
  final List<StreamController<Either<Failure, SpeechInputEvent>>> _openTurns =
      [];

  ScriptedSpeechInput(this.turns);

  @override
  Stream<Either<Failure, SpeechInputEvent>> listenForOneSentence() {
    listenCount++;
    if (turns.isNotEmpty) return Stream.fromIterable(turns.removeAt(0));
    final open = StreamController<Either<Failure, SpeechInputEvent>>();
    _openTurns.add(open);
    return open.stream;
  }

  @override
  Future<void> stopListening() async {}
}

class RecordingSpeechOutput implements SpeechOutputRepository {
  final List<String> spoken = [];

  @override
  Future<Either<Failure, Unit>> speak(String text) async {
    spoken.add(text);
    return const Right(unit);
  }

  final List<String> prepared = [];

  @override
  void prepare(String text) => prepared.add(text);

  @override
  Future<void> stopSpeaking() async {}
}

class ScriptedManager implements ChatRepository {
  final List<Either<Failure, ManagerEvent>> reply;
  final List<ManagerMessage> received = [];

  ScriptedManager(this.reply);

  @override
  Stream<Either<Failure, ManagerEvent>> sendMessage(ManagerMessage message) {
    received.add(message);
    return Stream.fromIterable(reply);
  }

  @override
  Future<Either<Failure, Unit>> resetConversation() async => const Right(unit);
}

/// A manager whose reply arrives whenever the test adds it.
class SlowManager extends ScriptedManager {
  final Stream<Either<Failure, ManagerEvent>> replyStream;

  SlowManager(this.replyStream) : super(const []);

  @override
  Stream<Either<Failure, ManagerEvent>> sendMessage(ManagerMessage message) {
    received.add(message);
    return replyStream;
  }
}

CallCubit buildCubit(
  ScriptedSpeechInput input,
  RecordingSpeechOutput output,
  ScriptedManager manager,
) {
  return CallCubit(
    ListenForOneSentence(input),
    StopListening(input),
    SpeakText(output),
    PrepareSpeech(output),
    StopSpeaking(output),
    SendMessageToManager(manager),
  );
}

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 50));

void main() {
  test(
    'hears a sentence, asks the manager by voice, speaks the answer, then listens again',
    () async {
      final input = ScriptedSpeechInput([
        const [
          Right(SpeechPartialResult('إيه حالة')),
          Right(SpeechFinalResult('إيه حالة storefront؟')),
        ],
      ]);
      final output = RecordingSpeechOutput();
      final manager = ScriptedManager(const [
        Right(ManagerToolActivity('mcp__hub__project_status')),
        Right(ManagerTextDelta('آخر PR اتعمله **merge** ')),
        Right(ManagerTextDelta('النهارده.')),
        Right(ManagerReplyCompleted(text: 'آخر PR اتعمله **merge** النهارده.')),
      ]);
      final cubit = buildCubit(input, output, manager);

      cubit.startCall();
      await settle();

      expect(
        manager.received.single,
        const ManagerMessage(
          text: 'إيه حالة storefront؟',
          channel: ConversationChannel.voice,
        ),
      );
      expect(output.spoken, [
        AppStrings.voiceFiller,
        'آخر PR اتعمله merge النهارده.',
      ]);
      expect(cubit.state.phase, CallPhase.listening);
      expect(input.listenCount, 2);
      await cubit.close();
    },
  );

  test(
    'says the manager\'s own "let me check" line before the answer',
    () async {
      final input = ScriptedSpeechInput([
        const [Right(SpeechFinalResult('إيه أخبار booking؟'))],
      ]);
      final output = RecordingSpeechOutput();
      final manager = ScriptedManager(const [
        Right(ManagerTextDelta('ثواني، هبص على booking.')),
        Right(ManagerToolActivity('mcp__hub__project_status')),
        Right(ManagerReplyCompleted(text: 'العميل رد النهارده.')),
      ]);
      final cubit = buildCubit(input, output, manager);

      cubit.startCall();
      await settle();

      expect(output.spoken, ['ثواني، هبص على booking.', 'العميل رد النهارده.']);
      await cubit.close();
    },
  );

  test(
    'says a short acknowledgement when the manager is silent too long',
    () async {
      final input = ScriptedSpeechInput([
        const [Right(SpeechFinalResult('إزيك؟'))],
      ]);
      final output = RecordingSpeechOutput();
      final reply = StreamController<Either<Failure, ManagerEvent>>();
      final manager = SlowManager(reply.stream);
      final cubit = buildCubit(input, output, manager);

      cubit.startCall();
      await Future<void>.delayed(const Duration(milliseconds: 4300));
      expect(output.spoken, [AppStrings.voiceAcknowledgement]);

      reply.add(const Right(ManagerReplyCompleted(text: 'الحمد لله تمام.')));
      await reply.close();
      await settle();
      expect(output.spoken, [
        AppStrings.voiceAcknowledgement,
        'الحمد لله تمام.',
      ]);
      await cubit.close();
    },
  );

  test('stays quiet when the manager answers quickly', () async {
    final input = ScriptedSpeechInput([
      const [Right(SpeechFinalResult('إزيك؟'))],
    ]);
    final output = RecordingSpeechOutput();
    final manager = ScriptedManager(const [
      Right(ManagerReplyCompleted(text: 'الحمد لله تمام.')),
    ]);
    final cubit = buildCubit(input, output, manager);

    cubit.startCall();
    await Future<void>.delayed(const Duration(milliseconds: 4300));
    expect(output.spoken, ['الحمد لله تمام.']);
    await cubit.close();
  });

  test('speaks each sentence as soon as it is written', () async {
    final input = ScriptedSpeechInput([
      const [Right(SpeechFinalResult('إيه الأخبار؟'))],
    ]);
    final output = RecordingSpeechOutput();
    final reply = StreamController<Either<Failure, ManagerEvent>>();
    final cubit = buildCubit(input, output, SlowManager(reply.stream));

    cubit.startCall();
    await settle();
    reply.add(const Right(ManagerTextDelta('فيه تلات سيشنات واقفة. ')));
    await settle();
    // Spoken before the manager has finished writing.
    expect(output.spoken, ['فيه تلات سيشنات واقفة.']);
    expect(cubit.state.phase, CallPhase.speaking);

    reply.add(const Right(ManagerTextDelta('أهمهم booking.')));
    reply.add(
      const Right(
        ManagerReplyCompleted(text: 'فيه تلات سيشنات واقفة. أهمهم booking.'),
      ),
    );
    await reply.close();
    await settle();
    expect(output.spoken, ['فيه تلات سيشنات واقفة.', 'أهمهم booking.']);
    expect(output.prepared, contains('فيه تلات سيشنات واقفة.'));
    await cubit.close();
  });

  test('keeps what was said, with the tools behind each answer', () async {
    final input = ScriptedSpeechInput([
      const [Right(SpeechFinalResult('إيه أخبار ورتل؟'))],
    ]);
    final manager = ScriptedManager(const [
      Right(ManagerToolActivity('ToolSearch')),
      Right(ManagerToolActivity('mcp__hub__pr_status')),
      Right(ManagerReplyCompleted(text: 'فيه PR مفتوح.')),
    ]);
    final cubit = buildCubit(input, RecordingSpeechOutput(), manager);

    cubit.startCall();
    await settle();

    final transcript = cubit.state.transcript;
    expect(transcript.map((turn) => turn.speaker), [
      CallSpeaker.owner,
      CallSpeaker.manager,
    ]);
    expect(transcript.first.text, 'إيه أخبار ورتل؟');
    expect(transcript.last.text, 'فيه PR مفتوح.');
    expect(transcript.last.toolNames, ['mcp__hub__pr_status']);
    await cubit.close();
  });

  test('keeps listening through real silence', () async {
    final input = ScriptedSpeechInput([
      const [Right(SpeechEndedWithoutWords())],
      const [Right(SpeechEndedWithoutWords())],
    ]);
    final cubit = buildCubit(
      input,
      RecordingSpeechOutput(),
      ScriptedManager(const []),
    );

    cubit.startCall();
    await settle();

    expect(input.listenCount, 3);
    expect(cubit.state.phase, CallPhase.listening);
    await cubit.close();
  });

  test('asks the owner to repeat when their words could not be made out', () async {
    final input = ScriptedSpeechInput([
      const [Right(SpeechSoundLevel(0.6)), Right(SpeechNotUnderstood())],
    ]);
    final output = RecordingSpeechOutput();
    final manager = ScriptedManager(const []);
    final cubit = buildCubit(input, output, manager);

    cubit.startCall();
    await settle();

    expect(output.spoken, [AppStrings.voiceDidNotCatch]);
    expect(manager.received, isEmpty);
    expect(input.listenCount, 2);
    expect(cubit.state.phase, CallPhase.listening);
    await cubit.close();
  });

  test('pauses before retrying a recognizer that failed to start', () async {
    final input = ScriptedSpeechInput([
      const [Right(SpeechTurnFailedToStart())],
    ]);
    final cubit = buildCubit(
      input,
      RecordingSpeechOutput(),
      ScriptedManager(const []),
    );

    cubit.startCall();
    await settle();
    expect(input.listenCount, 1);

    await Future<void>.delayed(const Duration(seconds: 1));
    expect(input.listenCount, 2);
    expect(cubit.state.isCallActive, isTrue);
    await cubit.close();
  });

  test(
    'stops with a clear message when the recognizer keeps failing to start',
    () async {
      final input = ScriptedSpeechInput(
        List.generate(
          6,
          (_) => const [
            Right<Failure, SpeechInputEvent>(SpeechTurnFailedToStart()),
          ],
        ),
      );
      final cubit = buildCubit(
        input,
        RecordingSpeechOutput(),
        ScriptedManager(const []),
      );

      cubit.startCall();
      await Future<void>.delayed(const Duration(seconds: 4));

      expect(cubit.state.isCallActive, isFalse);
      expect(
        cubit.state.failure,
        const SpeechUnavailableFailure(AppStrings.voiceNotHearing),
      );
      expect(input.listenCount, 5);
      await cubit.close();
    },
  );

  test('stops the call when the microphone permission is refused', () async {
    final input = ScriptedSpeechInput([
      const [Left(PermissionDeniedFailure())],
    ]);
    final cubit = buildCubit(
      input,
      RecordingSpeechOutput(),
      ScriptedManager(const []),
    );

    cubit.startCall();
    await settle();

    expect(cubit.state.isCallActive, isFalse);
    expect(cubit.state.failure, isA<PermissionDeniedFailure>());
    await cubit.close();
  });

  test('says nothing after hanging up while the manager is thinking', () async {
    final input = ScriptedSpeechInput([
      const [Right(SpeechFinalResult('خلي booking تكمّل'))],
    ]);
    final output = RecordingSpeechOutput();
    final managerReply = StreamController<Either<Failure, ManagerEvent>>();
    final manager = _ControlledManager(managerReply.stream);
    final cubit = CallCubit(
      ListenForOneSentence(input),
      StopListening(input),
      SpeakText(output),
      PrepareSpeech(output),
      StopSpeaking(output),
      SendMessageToManager(manager),
    );

    cubit.startCall();
    await settle();
    expect(cubit.state.phase, CallPhase.thinking);

    await cubit.endCall();
    managerReply.add(const Right(ManagerReplyCompleted(text: 'بعتها')));
    await settle();

    expect(output.spoken, isEmpty);
    expect(cubit.state.isCallActive, isFalse);
    await managerReply.close();
    await cubit.close();
  });

  test('muting stops listening and unmuting resumes it', () async {
    final input = ScriptedSpeechInput([]);
    final cubit = buildCubit(
      input,
      RecordingSpeechOutput(),
      ScriptedManager(const []),
    );

    cubit.startCall();
    await settle();
    await cubit.toggleMute();
    expect(cubit.state.isMuted, isTrue);
    expect(cubit.state.phase, CallPhase.idle);

    await cubit.toggleMute();
    await settle();
    expect(cubit.state.phase, CallPhase.listening);
    expect(input.listenCount, 2);
    await cubit.close();
  });
}

class _ControlledManager implements ChatRepository {
  final Stream<Either<Failure, ManagerEvent>> reply;

  _ControlledManager(this.reply);

  @override
  Stream<Either<Failure, ManagerEvent>> sendMessage(ManagerMessage message) =>
      reply;

  @override
  Future<Either<Failure, Unit>> resetConversation() async => const Right(unit);
}
