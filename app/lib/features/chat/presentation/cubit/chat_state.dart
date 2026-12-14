import 'package:equatable/equatable.dart';

import '../../domain/entities/chat_message.dart';

class ChatState extends Equatable {
  final List<ChatMessage> messages;

  const ChatState({this.messages = const []});

  bool get isManagerReplying =>
      messages.isNotEmpty &&
      messages.last.status == ChatMessageStatus.streaming;

  ChatState copyWith({List<ChatMessage>? messages}) =>
      ChatState(messages: messages ?? this.messages);

  @override
  List<Object?> get props => [messages];
}
