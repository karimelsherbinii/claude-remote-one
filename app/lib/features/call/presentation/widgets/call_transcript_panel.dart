import 'package:flutter/material.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_sizes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/default_side_panel.dart';
import '../../domain/entities/call_turn.dart';
import 'call_turn_entry.dart';

/// Mac side panel: everything said in the call, newest at the bottom.
class CallTranscriptPanel extends StatelessWidget {
  final List<CallTurn> transcript;
  final VoidCallback onContinueByTyping;
  final String assistantName;

  const CallTranscriptPanel({
    super.key,
    required this.transcript,
    required this.onContinueByTyping,
    required this.assistantName,
  });

  @override
  Widget build(BuildContext context) {
    final latestManagerIndex = transcript.lastIndexWhere(
      (turn) => turn.speaker == CallSpeaker.manager,
    );
    return DefaultSidePanel(
      title: AppStrings.callTranscript,
      width: AppSizes.callSidePanelWidth,
      footer: OutlinedButton(
        onPressed: onContinueByTyping,
        child: const Text(AppStrings.callContinueByTyping),
      ),
      child: transcript.isEmpty
          ? Text(
              AppStrings.callTranscriptEmpty,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
            )
          : ListView.separated(
              reverse: true,
              itemCount: transcript.length,
              separatorBuilder: (_, _) => SizedBox(height: AppSpacing.large),
              itemBuilder: (context, index) {
                final turnIndex = transcript.length - 1 - index;
                return CallTurnEntry(
                  turn: transcript[turnIndex],
                  isLatest: turnIndex == latestManagerIndex,
                  assistantName: assistantName,
                );
              },
            ),
    );
  }
}
