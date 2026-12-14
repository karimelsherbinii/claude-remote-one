import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_sizes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/call_duration_formatter.dart';
import '../../../../core/widgets/default_activity_spinner.dart';
import '../../../../core/widgets/default_round_icon_button.dart';
import '../cubit/voice_note_player_cubit.dart';
import '../cubit/voice_note_player_state.dart';

/// Play / pause, progress and time for one ready voice note.
class VoiceNotePlayerBar extends StatelessWidget {
  final int updateId;

  const VoiceNotePlayerBar({super.key, required this.updateId});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<VoiceNotePlayerCubit, VoiceNotePlayerState>(
      buildWhen: (previous, current) =>
          previous.activeUpdateId == updateId ||
          current.activeUpdateId == updateId ||
          previous.failedUpdateId != current.failedUpdateId,
      builder: (context, state) {
        final isActive = state.activeUpdateId == updateId;
        final phase = isActive ? state.phase : VoiceNotePlayerPhase.idle;
        final isPlaying = phase == VoiceNotePlayerPhase.playing;
        final textStyle = Theme.of(
          context,
        ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.extraSmall,
          children: [
            Row(
              spacing: AppSpacing.medium,
              children: [
                SizedBox.square(
                  dimension: AppSizes.minimumTouchTarget,
                  child: phase == VoiceNotePlayerPhase.loading
                      ? const Center(child: DefaultActivitySpinner())
                      : DefaultRoundIconButton(
                          icon: isPlaying
                              ? AppIcons.pauseVoiceNote
                              : AppIcons.playVoiceNote,
                          semanticLabel: isPlaying
                              ? AppStrings.pauseVoiceNote
                              : AppStrings.playVoiceNote,
                          variant: DefaultRoundIconButtonVariant
                              .neutralWithAccentIcon,
                          diameter: AppSizes.minimumTouchTarget,
                          onPressed: () => context
                              .read<VoiceNotePlayerCubit>()
                              .toggle(updateId),
                        ),
                ),
                Expanded(
                  child: LinearProgressIndicator(
                    value: isActive ? state.progress : 0,
                    color: AppColors.accent,
                    backgroundColor: AppColors.outline,
                    borderRadius: BorderRadius.circular(AppSpacing.hairline),
                  ),
                ),
                if (isActive && phase != VoiceNotePlayerPhase.loading)
                  Text(
                    CallDurationFormatter.format(state.position),
                    style: textStyle,
                    textDirection: TextDirection.ltr,
                  )
                else
                  Text(AppStrings.playVoiceNote, style: textStyle),
              ],
            ),
            if (state.failedUpdateId == updateId)
              Text(
                AppStrings.voiceNoteFailed,
                style: textStyle?.copyWith(color: AppColors.danger),
              ),
          ],
        );
      },
    );
  }
}
