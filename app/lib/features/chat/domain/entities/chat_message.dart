import 'package:equatable/equatable.dart';

import 'manager_error_kind.dart';
import 'voice_note.dart';

enum ChatAuthor { owner, manager }

enum ChatMessageStatus { streaming, complete, failed }

class ChatMessage extends Equatable {
  final String id;
  final ChatAuthor author;
  final String text;
  final ChatMessageStatus status;

  /// The tool the manager is using right now, while [status] is streaming.
  final String? currentToolName;

  /// Every tool the manager used for this reply, in order.
  final List<String> toolNames;

  /// Set when this is an update the manager sent on its own; it may be heard
  /// in the owner's voice.
  final VoiceNote? voiceNote;

  /// Set on a failed reply that signing Claude in on the Mac would fix.
  final ManagerErrorKind? errorKind;

  const ChatMessage({
    required this.id,
    required this.author,
    required this.text,
    this.status = ChatMessageStatus.complete,
    this.currentToolName,
    this.toolNames = const [],
    this.voiceNote,
    this.errorKind,
  });

  ChatMessage copyWith({
    String? text,
    ChatMessageStatus? status,
    String? currentToolName,
    List<String>? toolNames,
    VoiceNote? voiceNote,
    ManagerErrorKind? errorKind,
  }) {
    return ChatMessage(
      id: id,
      author: author,
      text: text ?? this.text,
      status: status ?? this.status,
      currentToolName: currentToolName,
      toolNames: toolNames ?? this.toolNames,
      voiceNote: voiceNote ?? this.voiceNote,
      errorKind: errorKind ?? this.errorKind,
    );
  }

  @override
  List<Object?> get props => [
    id,
    author,
    text,
    status,
    currentToolName,
    toolNames,
    voiceNote,
    errorKind,
  ];
}
