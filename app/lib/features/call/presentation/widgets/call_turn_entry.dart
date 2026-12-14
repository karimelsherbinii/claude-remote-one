import 'package:flutter/material.dart';

import '../../../../core/widgets/default_content_text.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/call_duration_formatter.dart';
import '../../../../core/utils/manager_tool_description.dart';
import '../../../../core/widgets/default_pill_chip.dart';
import '../../domain/entities/call_turn.dart';

/// "انت · 00:08" with what was said; the manager's turns show the tools it used.
class CallTurnEntry extends StatelessWidget {
  final CallTurn turn;

  /// The newest manager answer reads brighter than the older ones.
  final bool isLatest;

  /// What the manager is called ("المدير" until the owner renames it).
  final String assistantName;

  const CallTurnEntry({
    super.key,
    required this.turn,
    required this.isLatest,
    required this.assistantName,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isOwner = turn.speaker == CallSpeaker.owner;
    final toolsSummary = ManagerToolDescription.summarize(turn.toolNames);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.extraSmall,
      children: [
        Text(
          '${isOwner ? AppStrings.you : assistantName} · '
          '${CallDurationFormatter.format(turn.elapsed)}',
          style: textTheme.labelMedium?.copyWith(
            color: AppColors.textFaint,
            fontWeight: FontWeight.w400,
          ),
        ),
        if (toolsSummary.isNotEmpty)
          Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.extraSmall),
            child: DefaultPillChip(icon: AppIcons.done, label: toolsSummary),
          ),
        DefaultContentText(
          turn.text,
          style: textTheme.bodyMedium?.copyWith(
            color: isOwner || isLatest
                ? AppColors.textPrimary
                : AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
