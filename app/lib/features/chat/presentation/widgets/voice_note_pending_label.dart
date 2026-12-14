import 'package:flutter/material.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/default_activity_spinner.dart';

/// Shown while the hub is still recording the update in the owner's voice.
class VoiceNotePendingLabel extends StatelessWidget {
  const VoiceNotePendingLabel({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: AppSpacing.small,
      children: [
        const DefaultActivitySpinner(),
        Text(
          AppStrings.voiceNoteBeingMade,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}
