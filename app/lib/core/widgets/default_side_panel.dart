import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_spacing.dart';

/// The column on the end edge of a Mac screen (left in Arabic): a title,
/// its content, and an optional action pinned to the bottom.
class DefaultSidePanel extends StatelessWidget {
  final String title;
  final double width;
  final Widget child;
  final Widget? footer;

  const DefaultSidePanel({
    super.key,
    required this.title,
    required this.width,
    required this.child,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      decoration: const BoxDecoration(
        color: AppColors.navigationBackground,
        border: BorderDirectional(
          start: BorderSide(color: AppColors.divider, width: AppSizes.hairline),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screenEdge,
        AppSpacing.section - AppSpacing.extraSmall,
        AppSpacing.screenEdge,
        AppSpacing.screenEdge,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.extraLarge,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          Expanded(child: child),
          ?footer,
        ],
      ),
    );
  }
}
