import 'package:flutter/material.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_sizes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/default_round_icon_button.dart';
import '../../../../core/theme/app_icons.dart';

/// Mute, hang up (larger, in the middle) and continue by typing.
class CallControlsBar extends StatelessWidget {
  final bool isMuted;
  final VoidCallback onToggleMute;
  final VoidCallback onEndCall;
  final VoidCallback onContinueByTyping;

  const CallControlsBar({
    super.key,
    required this.isMuted,
    required this.onToggleMute,
    required this.onEndCall,
    required this.onContinueByTyping,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: AppSpacing.callControlsGap,
      children: [
        DefaultRoundIconButton(
          icon: isMuted ? AppIcons.microphoneMuted : AppIcons.microphone,
          semanticLabel: isMuted ? AppStrings.callUnmute : AppStrings.callMute,
          onPressed: onToggleMute,
          diameter: AppSizes.callControl,
        ),
        DefaultRoundIconButton(
          icon: AppIcons.endCall,
          semanticLabel: AppStrings.callEnd,
          onPressed: onEndCall,
          variant: DefaultRoundIconButtonVariant.danger,
          diameter: AppSizes.endCallControl,
        ),
        DefaultRoundIconButton(
          icon: AppIcons.continueByTyping,
          semanticLabel: AppStrings.callContinueByTyping,
          onPressed: onContinueByTyping,
          diameter: AppSizes.callControl,
        ),
      ],
    );
  }
}
