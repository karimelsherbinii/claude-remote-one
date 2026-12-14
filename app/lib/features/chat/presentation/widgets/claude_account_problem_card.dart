import 'package:flutter/material.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/default_content_text.dart';
import '../../../../core/widgets/default_surface_card.dart';
import '../../domain/entities/manager_error_kind.dart';

/// In place of a red error when the Mac's Claude account is signed out or
/// used up: what happened, Claude's own words, and a way to sign in.
class ClaudeAccountProblemCard extends StatelessWidget {
  final ManagerErrorKind kind;
  final String detail;
  final VoidCallback onSignIn;

  const ClaudeAccountProblemCard({
    super.key,
    required this.kind,
    required this.detail,
    required this.onSignIn,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return DefaultSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.medium,
        children: [
          Text(switch (kind) {
            ManagerErrorKind.usageLimit => AppStrings.claudeUsageLimitReached,
            ManagerErrorKind.signedOut => AppStrings.claudeSignedOutProblem,
          }, style: textTheme.bodyLarge),
          DefaultContentText(
            detail,
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          FilledButton(
            onPressed: onSignIn,
            child: Text(switch (kind) {
              ManagerErrorKind.usageLimit => AppStrings.switchClaudeAccount,
              ManagerErrorKind.signedOut => AppStrings.signInToClaude,
            }),
          ),
        ],
      ),
    );
  }
}
