import 'package:command_center/core/error/failures.dart';
import 'package:command_center/features/chat/domain/entities/chat_message.dart';
import 'package:command_center/features/chat/domain/entities/manager_error_kind.dart';
import 'package:command_center/features/chat/domain/entities/manager_event.dart';
import 'package:command_center/features/chat/domain/entities/manager_message.dart';
import 'package:command_center/features/chat/domain/entities/manager_update.dart';
import 'package:command_center/features/chat/domain/entities/voice_note.dart';
import 'package:command_center/features/chat/domain/repositories/chat_repository.dart';
import 'package:command_center/features/chat/domain/repositories/manager_updates_repository.dart';
import 'package:command_center/features/chat/domain/usecases/get_manager_updates.dart';
import 'package:command_center/features/chat/domain/usecases/reset_manager_conversation.dart';
import 'package:command_center/features/chat/domain/usecases/send_message_to_manager.dart';
import 'package:command_center/features/chat/presentation/cubit/chat_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

class ScriptedChatRepository implements ChatRepository {
  final List<Either<Failure, ManagerEvent>> script;

  ScriptedChatRepository(this.script);

  @override
  Stream<Either<Failure, ManagerEvent>> sendMessage(ManagerMessage message) =>
      Stream.fromIterable(script);

  @override
  Future<Either<Failure, Unit>> resetConversation() async => const Right(unit);
}

/// Answers every update check with what [updates] holds at that moment,
/// filtered by `after` like the hub does.
class ScriptedUpdatesRepository implements ManagerUpdatesRepository {
  List<ManagerUpdate> updates = [];
  final List<int> askedAfter = [];

  @override
  Future<Either<Failure, List<ManagerUpdate>>> getUpdates({
    required int after,
  }) async {
    askedAfter.add(after);
    return Right(updates.where((update) => update.id > after).toList());
  }

  @override
  Future<Either<Failure, String>> getVoiceNoteFile(int updateId) async =>
      const Left(NetworkFailure());
}

ManagerUpdate updateWith(int id, String text, VoiceNoteStatus status) =>
    ManagerUpdate(
      id: id,
      createdAt: DateTime(2026, 11, 29),
      text: text,
      voiceNote: VoiceNote(updateId: id, status: status),
    );

ChatCubit cubitWith(
  List<Either<Failure, ManagerEvent>> script, {
  ScriptedUpdatesRepository? updates,
}) {
  final repository = ScriptedChatRepository(script);
  return ChatCubit(
    SendMessageToManager(repository),
    ResetManagerConversation(repository),
    GetManagerUpdates(updates ?? ScriptedUpdatesRepository()),
  );
}

void main() {
  test('streams the reply, then keeps the final answer', () async {
    final cubit = cubitWith(const [
      Right(ManagerToolActivity('mcp__hub__pr_status')),
      Right(ManagerTextDelta('بشوف… ')),
      Right(ManagerReplyCompleted(text: 'PR 39 اتعمله merge')),
    ]);
    cubit.send('PR 39؟');
    await cubit.stream.firstWhere((state) => !state.isManagerReplying);

    expect(cubit.state.messages.map((message) => message.author), [
      ChatAuthor.owner,
      ChatAuthor.manager,
    ]);
    expect(cubit.state.messages.last.text, 'PR 39 اتعمله merge');
    expect(cubit.state.messages.last.status, ChatMessageStatus.complete);
    await cubit.close();
  });

  test('marks the reply failed when the hub cannot be reached', () async {
    final cubit = cubitWith(const [Left(NetworkFailure())]);
    cubit.send('مرحبا');
    await cubit.stream.firstWhere((state) => !state.isManagerReplying);

    expect(cubit.state.messages.last.status, ChatMessageStatus.failed);
    await cubit.close();
  });

  test('ignores a new message while the manager is still replying', () async {
    final cubit = cubitWith(const []);
    cubit.send('أول');
    cubit.send('تاني');
    expect(
      cubit.state.messages
          .where((message) => message.author == ChatAuthor.owner)
          .length,
      1,
    );
    await cubit.close();
  });

  test('adds manager updates to the chat with their voice notes', () async {
    final updates = ScriptedUpdatesRepository()
      ..updates = [
        updateWith(1, 'booking خلصت.', VoiceNoteStatus.ready),
        updateWith(2, 'storefront محتاجاك.', VoiceNoteStatus.pending),
      ];
    final cubit = cubitWith(const [], updates: updates);
    await cubit.refreshUpdates();

    expect(cubit.state.messages.map((message) => message.text), [
      'booking خلصت.',
      'storefront محتاجاك.',
    ]);
    expect(
      cubit.state.messages.last.voiceNote,
      const VoiceNote(updateId: 2, status: VoiceNoteStatus.pending),
    );
    await cubit.close();
  });

  test('a voice note that was being made turns ready in place', () async {
    final updates = ScriptedUpdatesRepository()
      ..updates = [updateWith(1, 'booking خلصت.', VoiceNoteStatus.pending)];
    final cubit = cubitWith(const [], updates: updates);
    await cubit.refreshUpdates();
    updates.updates = [
      updateWith(1, 'booking خلصت.', VoiceNoteStatus.ready),
      updateWith(2, 'جديد.', VoiceNoteStatus.pending),
    ];
    await cubit.refreshUpdates();

    // Asked from before the pending note, so its new state comes back.
    expect(updates.askedAfter, [0, 0]);
    expect(cubit.state.messages.length, 2);
    expect(cubit.state.messages.first.voiceNote?.status, VoiceNoteStatus.ready);
    await cubit.close();
  });

  test('does not add the same update twice', () async {
    final updates = ScriptedUpdatesRepository()
      ..updates = [updateWith(1, 'booking خلصت.', VoiceNoteStatus.ready)];
    final cubit = cubitWith(const [], updates: updates);
    await cubit.refreshUpdates();
    await cubit.refreshUpdates();

    expect(updates.askedAfter, [0, 1]);
    expect(cubit.state.messages.length, 1);
    await cubit.close();
  });

  test('waits for a streaming reply before adding updates', () async {
    final updates = ScriptedUpdatesRepository()
      ..updates = [updateWith(1, 'booking خلصت.', VoiceNoteStatus.ready)];
    final cubit = cubitWith(const [], updates: updates);
    cubit.send('أخبار؟');
    await cubit.refreshUpdates();

    // Checked while the reply was still streaming: the hub was not asked.
    expect(updates.askedAfter, isEmpty);
    await cubit.close();
  });

  test(
    'a used-up Claude account is marked so chat can offer sign-in',
    () async {
      final cubit = cubitWith(const [
        Right(
          ManagerReplyCompleted(
            text: '',
            errorMessage: "You've hit your weekly limit · resets Nov 30 at 7pm",
            errorKind: ManagerErrorKind.usageLimit,
          ),
        ),
      ]);
      cubit.send('أخبار؟');
      await cubit.stream.firstWhere((state) => !state.isManagerReplying);

      expect(cubit.state.messages.last.status, ChatMessageStatus.failed);
      expect(cubit.state.messages.last.errorKind, ManagerErrorKind.usageLimit);
      await cubit.close();
    },
  );
}
