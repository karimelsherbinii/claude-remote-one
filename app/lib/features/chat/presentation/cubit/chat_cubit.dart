import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/failure_user_message.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../../../../core/utils/manager_tool_description.dart';
import '../../domain/entities/chat_message.dart';
import '../../domain/entities/manager_event.dart';
import '../../domain/entities/manager_message.dart';
import '../../domain/entities/manager_update.dart';
import '../../domain/entities/voice_note.dart';
import '../../domain/usecases/get_manager_updates.dart';
import '../../domain/usecases/reset_manager_conversation.dart';
import '../../domain/usecases/send_message_to_manager.dart';
import 'chat_state.dart';

/// The conversation with the manager. App-wide, so the projects screen and
/// the call screen can feed it too.
@lazySingleton
class ChatCubit extends Cubit<ChatState> {
  final SendMessageToManager _sendMessageToManager;
  final ResetManagerConversation _resetManagerConversation;
  final GetManagerUpdates _getManagerUpdates;
  StreamSubscription<Either<Failure, ManagerEvent>>? _replySubscription;
  int _nextMessageNumber = 0;

  static const Duration _updatesInterval = Duration(seconds: 15);
  Timer? _updatesTimer;

  /// The newest manager update already in the chat.
  int _lastUpdateId = 0;

  ChatCubit(
    this._sendMessageToManager,
    this._resetManagerConversation,
    this._getManagerUpdates,
  ) : super(const ChatState());

  /// Checks the hub for updates now and every [_updatesInterval].
  void watchUpdates() {
    _updatesTimer?.cancel();
    refreshUpdates();
    _updatesTimer = Timer.periodic(_updatesInterval, (_) => refreshUpdates());
  }

  /// Adds new manager updates to the chat and refreshes the state of voice
  /// notes still being made. Waits while a reply streams, so the reply stays
  /// the last message.
  Future<void> refreshUpdates() async {
    if (isClosed || state.isManagerReplying) return;
    final pendingIds = [
      for (final message in state.messages)
        if (message.voiceNote?.status == VoiceNoteStatus.pending)
          message.voiceNote!.updateId,
    ];
    final after = pendingIds.isEmpty
        ? _lastUpdateId
        : math.min(_lastUpdateId, pendingIds.reduce(math.min) - 1);
    final result = await _getManagerUpdates(
      GetManagerUpdatesParams(after: after),
    );
    if (isClosed || state.isManagerReplying) return;
    // Being offline now and then is fine: the next check catches up.
    result.fold((_) {}, _mergeUpdates);
  }

  void _mergeUpdates(List<ManagerUpdate> updates) {
    if (updates.isEmpty) return;
    final messages = [...state.messages];
    for (final update in updates) {
      final index = messages.indexWhere(
        (message) => message.voiceNote?.updateId == update.id,
      );
      if (index >= 0) {
        messages[index] = messages[index].copyWith(voiceNote: update.voiceNote);
      } else if (update.id > _lastUpdateId) {
        messages.add(
          ChatMessage(
            id: 'update-${update.id}',
            author: ChatAuthor.manager,
            text: update.text,
            voiceNote: update.voiceNote,
          ),
        );
      }
      _lastUpdateId = math.max(_lastUpdateId, update.id);
    }
    emit(state.copyWith(messages: messages));
  }

  void send(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty || state.isManagerReplying) return;
    final reply = ChatMessage(
      id: _newMessageId(),
      author: ChatAuthor.manager,
      text: '',
      status: ChatMessageStatus.streaming,
    );
    emit(
      state.copyWith(
        messages: [
          ...state.messages,
          ChatMessage(
            id: _newMessageId(),
            author: ChatAuthor.owner,
            text: trimmed,
          ),
          reply,
        ],
      ),
    );
    _replySubscription =
        _sendMessageToManager(
          ManagerMessage(text: trimmed, channel: ConversationChannel.chat),
        ).listen(
          (result) => result.fold(_failReply, _applyManagerEvent),
          onDone: _completeReplyIfStillStreaming,
        );
  }

  Future<void> startNewConversation() async {
    await _replySubscription?.cancel();
    final result = await _resetManagerConversation(const NoParams());
    result.fold(
      (failure) => emit(
        state.copyWith(
          messages: [
            ...state.messages,
            ChatMessage(
              id: _newMessageId(),
              author: ChatAuthor.manager,
              text: failure.userMessage,
              status: ChatMessageStatus.failed,
            ),
          ],
        ),
      ),
      (_) => emit(const ChatState()),
    );
  }

  void _applyManagerEvent(ManagerEvent event) {
    final reply = state.messages.last;
    final updated = switch (event) {
      ManagerTextDelta(:final text) => reply.copyWith(
        text: reply.text + text,
        currentToolName: reply.currentToolName,
      ),
      ManagerToolActivity(:final toolName) => reply.copyWith(
        currentToolName: toolName,
        toolNames: ManagerToolDescription.isVisible(toolName)
            ? [...reply.toolNames, toolName]
            : reply.toolNames,
      ),
      ManagerReplyCompleted(
        :final text,
        :final errorMessage,
        :final errorKind,
      ) =>
        reply.copyWith(
          // The final answer replaces progress notes streamed before it.
          text: errorMessage ?? (text.isNotEmpty ? text : reply.text),
          status: errorMessage == null
              ? ChatMessageStatus.complete
              : ChatMessageStatus.failed,
          errorKind: errorKind,
        ),
    };
    _replaceLastMessage(updated);
  }

  void _failReply(Failure failure) {
    _replaceLastMessage(
      state.messages.last.copyWith(
        text: failure.userMessage,
        status: ChatMessageStatus.failed,
      ),
    );
  }

  void _completeReplyIfStillStreaming() {
    if (state.isManagerReplying) {
      _replaceLastMessage(
        state.messages.last.copyWith(status: ChatMessageStatus.complete),
      );
    }
  }

  void _replaceLastMessage(ChatMessage message) {
    if (isClosed || state.messages.isEmpty) return;
    emit(
      state.copyWith(
        messages: [
          ...state.messages.sublist(0, state.messages.length - 1),
          message,
        ],
      ),
    );
  }

  String _newMessageId() => 'message-${_nextMessageNumber++}';

  @override
  Future<void> close() async {
    _updatesTimer?.cancel();
    await _replySubscription?.cancel();
    return super.close();
  }
}
