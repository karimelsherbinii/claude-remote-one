import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_sizes.dart';
import '../../../../core/widgets/default_content_width.dart';
import '../../../../core/widgets/default_message_view.dart';
import '../../../../core/widgets/default_screen_header.dart';
import '../../../../core/widgets/default_square_icon_button.dart';
import '../cubit/chat_cubit.dart';
import '../cubit/chat_state.dart';
import '../widgets/chat_composer.dart';
import '../widgets/chat_message_list.dart';
import '../../../../core/theme/app_icons.dart';

class ChatPage extends StatelessWidget {
  final VoidCallback onStartCall;

  /// Opens signing Claude in on the Mac (signed out or limit reached).
  final VoidCallback onSignInToClaude;

  /// What the manager is called ("المدير" until the owner renames it).
  final String assistantName;

  /// Mac and tablet: a labeled "new conversation" button and a joined composer.
  final bool showsWideLayout;

  const ChatPage({
    super.key,
    required this.onStartCall,
    required this.onSignInToClaude,
    required this.assistantName,
    required this.showsWideLayout,
  });

  @override
  Widget build(BuildContext context) {
    final chatCubit = context.read<ChatCubit>();
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: DefaultContentWidth(
          child: BlocBuilder<ChatCubit, ChatState>(
            builder: (context, state) => Column(
              children: [
                DefaultScreenHeader(
                  title: AppStrings.chatTitle,
                  subtitle: Text(
                    AppStrings.chatWith(assistantName),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  trailing: showsWideLayout
                      ? OutlinedButton.icon(
                          // The theme's full-width minimum breaks inside the
                          // header row; this one sizes to its label.
                          style: OutlinedButton.styleFrom(
                            minimumSize: Size(0, AppSizes.minimumTouchTarget),
                          ),
                          onPressed: chatCubit.startNewConversation,
                          icon: const Icon(AppIcons.newConversation),
                          label: const Text(AppStrings.newConversation),
                        )
                      : DefaultSquareIconButton(
                          icon: AppIcons.newConversation,
                          semanticLabel: AppStrings.newConversation,
                          onPressed: chatCubit.startNewConversation,
                        ),
                  showsBottomDivider: true,
                ),
                Expanded(
                  child: state.messages.isEmpty
                      ? const DefaultMessageView(
                          icon: AppIcons.emptyChat,
                          title: AppStrings.chatEmptyTitle,
                          message: AppStrings.chatEmptyMessage,
                        )
                      : ChatMessageList(
                          messages: state.messages,
                          onSignInToClaude: onSignInToClaude,
                          assistantName: assistantName,
                        ),
                ),
                ChatComposer(
                  isEnabled: !state.isManagerReplying,
                  onSend: chatCubit.send,
                  onStartCall: onStartCall,
                  layout: showsWideLayout
                      ? ChatComposerLayout.joined
                      : ChatComposerLayout.separated,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
