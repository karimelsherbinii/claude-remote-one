import 'package:flutter/material.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/error/failure_user_message.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/default_status_dot.dart';
import '../cubit/projects_state.dart';

/// "● اللاب متصل · 3 جلسات شغالة" under the home title.
class LaptopStatusLine extends StatelessWidget {
  final ProjectsState state;

  const LaptopStatusLine({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final (color, text) = switch (state) {
      ProjectsLoading() => (AppColors.textFaint, AppStrings.connectingToLaptop),
      ProjectsLoaded loaded => (
        AppColors.accent,
        AppStrings.laptopConnectedWithSessions(loaded.runningSessionCount),
      ),
      ProjectsFailed(:final failure) => (
        AppColors.attention,
        failure.userMessage,
      ),
    };
    return Row(
      spacing: AppSpacing.small,
      children: [
        DefaultStatusDot(color: color),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
        ),
      ],
    );
  }
}
