import 'package:flutter/material.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/default_key_hint.dart';

/// "[Space] تقاطعه  [M] تكتم  [Esc] تقفل" under the call controls on the Mac.
class CallKeyHints extends StatelessWidget {
  const CallKeyHints({super.key});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: AppSpacing.large,
      runSpacing: AppSpacing.small,
      children: const [
        DefaultKeyHint(keyLabel: 'Space', action: AppStrings.shortcutInterrupt),
        DefaultKeyHint(keyLabel: 'M', action: AppStrings.shortcutMute),
        DefaultKeyHint(keyLabel: 'Esc', action: AppStrings.shortcutEnd),
      ],
    );
  }
}
