import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Small muted heading above a group of settings or rows.
class DefaultSectionLabel extends StatelessWidget {
  final String text;
  final Color color;

  const DefaultSectionLabel({
    super.key,
    required this.text,
    this.color = AppColors.textSecondary,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
