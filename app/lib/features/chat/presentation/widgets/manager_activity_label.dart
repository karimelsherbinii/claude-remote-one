import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/manager_tool_description.dart';
import '../../../../core/widgets/default_activity_spinner.dart';

/// "◌ بيبعت أمرك للـ session…" while a reply is on its way.
class ManagerActivityLabel extends StatelessWidget {
  final String? toolName;

  const ManagerActivityLabel({super.key, required this.toolName});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.medium - AppSpacing.hairline,
      children: [
        const DefaultActivitySpinner(),
        Flexible(
          child: Text(
            ManagerToolDescription.describe(toolName ?? ''),
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
        ),
      ],
    );
  }
}
