import 'package:flutter/material.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/manager_tool_description.dart';
import '../../../../core/widgets/default_surface_card.dart';
import 'manager_step_row.dart';

/// The tools the manager used for this answer; the last one is still running.
class ManagerStepsList extends StatelessWidget {
  static const int _visibleStepCount = 3;

  final List<String> toolNames;

  const ManagerStepsList({super.key, required this.toolNames});

  @override
  Widget build(BuildContext context) {
    final firstVisible = (toolNames.length - _visibleStepCount).clamp(
      0,
      toolNames.length,
    );
    final lastIndex = toolNames.length - 1;
    return Semantics(
      label: AppStrings.callManagerSteps,
      container: true,
      child: DefaultSurfaceCard(
        padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.large,
          vertical: AppSpacing.compact,
        ),
        child: Column(
          children: [
            for (var index = firstVisible; index <= lastIndex; index++) ...[
              if (index > firstVisible) const Divider(),
              ManagerStepRow(
                isDone: index < lastIndex,
                description: index < lastIndex
                    ? ManagerToolDescription.describeDone(toolNames[index])
                    : ManagerToolDescription.describe(toolNames[index]),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
