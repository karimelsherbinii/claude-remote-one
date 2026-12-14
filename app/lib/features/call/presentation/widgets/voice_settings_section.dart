import 'package:flutter/material.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/default_section_label.dart';
import '../../../../core/widgets/default_surface_card.dart';
import '../extensions/speech_voice_label.dart';

/// "الصوت": which voice the hub speaks with, and the voice features that are
/// not built yet, shown switched off and disabled.
class VoiceSettingsSection extends StatelessWidget {
  final String? speechVoice;

  const VoiceSettingsSection({super.key, required this.speechVoice});

  @override
  Widget build(BuildContext context) {
    final valueStyle = Theme.of(
      context,
    ).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.medium - AppSpacing.hairline,
      children: [
        const DefaultSectionLabel(text: AppStrings.voiceSection),
        DefaultSurfaceCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              ListTile(
                title: const Text(AppStrings.managerVoice),
                trailing: Text(
                  SpeechVoiceLabel.describe(speechVoice),
                  style: valueStyle,
                ),
              ),
              const Divider(),
              const SwitchListTile(
                value: false,
                onChanged: null,
                title: Text(AppStrings.wakeWord),
                subtitle: Text(AppStrings.wakeWordHint),
              ),
              const Divider(),
              const SwitchListTile(
                value: false,
                onChanged: null,
                title: Text(AppStrings.readChatAloud),
                subtitle: Text(AppStrings.notBuiltYet),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
