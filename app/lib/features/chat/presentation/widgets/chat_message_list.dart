import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/chat_message.dart';
import 'owner_message_bubble.dart';
import 'manager_message_view.dart';

/// Newest message at the bottom; the list sticks to the bottom as replies stream.
class ChatMessageList extends StatelessWidget {
  final List<ChatMessage> messages;
  final VoidCallback onSignInToClaude;
  final String assistantName;

  const ChatMessageList({
    super.key,
    required this.messages,
    required this.onSignInToClaude,
    required this.assistantName,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      reverse: true,
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.screenEdge,
        vertical: AppSpacing.large,
      ),
      itemCount: messages.length,
      separatorBuilder: (_, _) => SizedBox(height: AppSpacing.large),
      itemBuilder: (context, index) {
        final message = messages[messages.length - 1 - index];
        return switch (message.author) {
          ChatAuthor.owner => OwnerMessageBubble(
            key: ValueKey(message.id),
            message: message,
          ),
          ChatAuthor.manager => ManagerMessageView(
            key: ValueKey(message.id),
            message: message,
            onSignInToClaude: onSignInToClaude,
            assistantName: assistantName,
          ),
        };
      },
    );
  }
}
