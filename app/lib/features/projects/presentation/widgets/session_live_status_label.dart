import 'package:flutter/material.dart';

import '../../../../core/theme/app_sizes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/default_status_dot.dart';
import '../../domain/entities/session_live_status.dart';
import '../extensions/session_live_status_appearance.dart';

class SessionLiveStatusLabel extends StatelessWidget {
  final SessionLiveStatus status;

  const SessionLiveStatusLabel({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.compact,
      children: [
        DefaultStatusDot(
          color: status.dotColor,
          diameter: AppSizes.smallStatusDot,
        ),
        Text(
          status.label,
          style: Theme.of(
            context,
          ).textTheme.labelMedium?.copyWith(color: status.labelColor),
        ),
      ],
    );
  }
}
