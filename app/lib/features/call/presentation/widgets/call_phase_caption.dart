import 'package:flutter/material.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/call_phase.dart';
import '../cubit/call_state.dart';
import 'voice_level_bars.dart';

/// What goes under the orb: the level bars while listening, a short status
/// while thinking, the spoken answer while speaking.
class CallPhaseCaption extends StatelessWidget {
  static const int _maximumReplyLines = 6;

  final CallState state;

  const CallPhaseCaption({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final hintStyle = textTheme.bodyMedium?.copyWith(
      color: AppColors.textSecondary,
    );
    final (
      Widget? leading,
      String title,
      Color titleColor,
      String? hint,
    ) = switch (state) {
      CallState(isMuted: true) => (
        null,
        AppStrings.callMuted,
        AppColors.textPrimary,
        AppStrings.callMutedHint,
      ),
      CallState(phase: CallPhase.listening) => (
        VoiceLevelBars(soundLevel: state.soundLevel),
        AppStrings.callListening,
        AppColors.accent,
        state.heardText.isEmpty
            ? AppStrings.callListeningHint
            : state.heardText,
      ),
      CallState(phase: CallPhase.speaking) => (
        null,
        state.replyText,
        AppColors.textPrimary,
        AppStrings.callSpeakingHint,
      ),
      _ => (null, AppStrings.callThinking, AppColors.textPrimary, null),
    };
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: AppSpacing.extraLarge),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.medium + AppSpacing.hairline,
        children: [
          ?leading,
          Text(
            title,
            textAlign: TextAlign.center,
            maxLines: _maximumReplyLines,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleLarge?.copyWith(color: titleColor),
          ),
          if (hint != null)
            Text(
              hint,
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: hintStyle,
            ),
        ],
      ),
    );
  }
}
