import 'package:equatable/equatable.dart';

/// Where a message to the manager comes from. A voice message gets a short,
/// speakable answer.
enum ConversationChannel { chat, voice }

class ManagerMessage extends Equatable {
  final String text;
  final ConversationChannel channel;

  const ManagerMessage({required this.text, required this.channel});

  @override
  List<Object?> get props => [text, channel];
}
