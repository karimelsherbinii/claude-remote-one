import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/manager_tool_description.dart';
import '../../../../core/widgets/default_pill_chip.dart';
import '../../../../core/widgets/default_rich_message_text.dart';
import '../../domain/entities/chat_message.dart';
import 'manager_activity_label.dart';
import 'claude_account_problem_card.dart';
import 'voice_note_view.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_icons.dart';

/// The manager's reply on the start edge, without a bubble: what it did as a
/// small chip, then the answer. While streaming, what it is doing now.
/// An update the manager sent on its own is marked and carries its voice note.
class ManagerMessageView extends StatelessWidget {
  static const double _maximumWidthShare = 0.92;

  final ChatMessage message;

  /// Opens signing Claude in on the Mac, for a reply that failed on it.
  final VoidCallback onSignInToClaude;

  /// What the manager is called ("المدير" until the owner renames it).
  final String assistantName;

  const ManagerMessageView({
    super.key,
    required this.message,
    required this.onSignInToClaude,
    required this.assistantName,
  });

  @override
  Widget build(BuildContext context) {
    final isStreaming = message.status == ChatMessageStatus.streaming;
    final toolsSummary = ManagerToolDescription.summarize(message.toolNames);
    final voiceNote = message.voiceNote;
    final accountProblem = message.status == ChatMessageStatus.failed
        ? message.errorKind
        : null;
    return FractionallySizedBox(
      widthFactor: _maximumWidthShare,
      alignment: AlignmentDirectional.centerStart,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.small,
        children: [
          if (voiceNote != null)
            DefaultPillChip(
              icon: AppIcons.managerTab,
              label: AppStrings.updateFrom(assistantName),
            ),
          if (!isStreaming && toolsSummary.isNotEmpty)
            DefaultPillChip(icon: AppIcons.done, label: toolsSummary),
          if (accountProblem != null)
            ClaudeAccountProblemCard(
              kind: accountProblem,
              detail: message.text,
              onSignIn: onSignInToClaude,
            )
          else if (message.text.isNotEmpty)
            DefaultRichMessageText(
              text: message.text,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: message.status == ChatMessageStatus.failed
                    ? AppColors.danger
                    : AppColors.textPrimary,
              ),
            ),
          if (isStreaming)
            ManagerActivityLabel(toolName: message.currentToolName),
          if (voiceNote != null) VoiceNoteView(voiceNote: voiceNote),
        ],
      ),
    );
  }
}
