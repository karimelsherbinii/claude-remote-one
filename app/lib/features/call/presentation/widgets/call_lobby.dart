import 'package:flutter/material.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/error/failure_user_message.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/call_phase.dart';
import '../../../../core/widgets/default_key_hint.dart';
import 'voice_orb.dart';

/// The resting orb on the home screen with "touch the orb and talk to me".
/// Shows why the last call stopped, if it failed.
class CallLobby extends StatelessWidget {
  final Failure? lastCallFailure;
  final VoidCallback onStartCall;

  /// Mac: "أو دوس [Space]" under the prompt.
  final bool showsKeyboardHint;

  const CallLobby({
    super.key,
    required this.lastCallFailure,
    required this.onStartCall,
    this.showsKeyboardHint = false,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final failure = lastCallFailure;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: AppSpacing.large,
      children: [
        VoiceOrb(
          phase: CallPhase.idle,
          soundLevel: 0,
          semanticLabel: AppStrings.callStart,
          onTap: onStartCall,
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.extraLarge),
          child: Column(
            spacing: AppSpacing.small,
            children: [
              Text(
                AppStrings.homeOrbPrompt,
                textAlign: TextAlign.center,
                style: textTheme.titleLarge,
              ),
              Text(
                failure?.userMessage ?? AppStrings.homeOrbHint,
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(
                  color: failure == null
                      ? AppColors.textSecondary
                      : AppColors.attention,
                ),
              ),
            ],
          ),
        ),
        if (showsKeyboardHint)
          const DefaultKeyHint(
            keyLabel: 'Space',
            action: AppStrings.callStartShortcut,
          ),
      ],
    );
  }
}
