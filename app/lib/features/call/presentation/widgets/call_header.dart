import 'package:flutter/material.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_spacing.dart';
import 'call_duration_text.dart';
import 'laptop_connection_chip.dart';

/// Title and timer on the start edge, laptop status on the end edge.
class CallHeader extends StatelessWidget {
  final DateTime? startedAt;
  final bool isLaptopConnected;
  final String assistantName;

  const CallHeader({
    super.key,
    required this.startedAt,
    required this.assistantName,
    required this.isLaptopConnected,
  });

  @override
  Widget build(BuildContext context) {
    final startedAt = this.startedAt;
    return Row(
      spacing: AppSpacing.medium,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.extraSmall,
            children: [
              Text(
                AppStrings.callWith(assistantName),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (startedAt != null) CallDurationText(startedAt: startedAt),
            ],
          ),
        ),
        LaptopConnectionChip(isConnected: isLaptopConnected),
      ],
    );
  }
}
