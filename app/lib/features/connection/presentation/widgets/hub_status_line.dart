import 'package:flutter/material.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/error/failure_user_message.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/default_status_dot.dart';
import '../cubit/hub_status_state.dart';

/// "● متصل · رد في 0.4 ثانية", or why the hub cannot be reached.
class HubStatusLine extends StatelessWidget {
  final HubStatusState state;

  const HubStatusLine({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final (color, text) = switch (state) {
      HubStatusChecking() => (
        AppColors.textFaint,
        AppStrings.checkingConnection,
      ),
      HubStatusReachable(:final status) => (
        AppColors.accent,
        AppStrings.connectedWithResponseTime(
          (status.responseTime.inMilliseconds / 1000).toStringAsFixed(1),
        ),
      ),
      HubStatusUnreachable(:final failure) => (
        AppColors.attention,
        failure.userMessage,
      ),
    };
    return Row(
      spacing: AppSpacing.small,
      children: [
        DefaultStatusDot(color: color),
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
        ),
      ],
    );
  }
}
