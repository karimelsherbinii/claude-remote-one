import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';

/// Title block at the top of a screen: an optional back button, the title
/// with an optional line under it, and an optional action on the end edge.
class DefaultScreenHeader extends StatelessWidget {
  final String title;
  final Widget? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final bool showsBottomDivider;

  const DefaultScreenHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.showsBottomDivider = false,
  });

  @override
  Widget build(BuildContext context) {
    final header = Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        leading == null ? AppSpacing.screenEdge : AppSpacing.medium,
        AppSpacing.headerTop,
        AppSpacing.screenEdge,
        AppSpacing.medium,
      ),
      child: Row(
        spacing: AppSpacing.small,
        children: [
          ?leading,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.extraSmall,
              children: [
                Text(title, style: Theme.of(context).textTheme.headlineSmall),
                ?subtitle,
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
    if (!showsBottomDivider) return header;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [header, const Divider()],
    );
  }
}
