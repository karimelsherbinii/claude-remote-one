import 'package:flutter/material.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/claude_account.dart';

/// First step: what will happen, the current account, and the button that
/// starts signing in.
class ClaudeSignInIntro extends StatelessWidget {
  final ClaudeAccount? account;
  final bool isStarting;
  final String? errorMessage;
  final VoidCallback onOpenSignInPage;

  const ClaudeSignInIntro({
    super.key,
    required this.account,
    required this.isStarting,
    required this.errorMessage,
    required this.onOpenSignInPage,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final email = account?.email;
    final errorMessage = this.errorMessage;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.medium,
      children: [
        Text(AppStrings.claudeSignInExplanation, style: textTheme.bodyLarge),
        Text(
          AppStrings.claudeSignInAffectsMac,
          style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
        ),
        if (email != null)
          Text(
            AppStrings.claudeSignInCurrentAccount(email),
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        if (errorMessage != null)
          Text(
            errorMessage,
            style: textTheme.bodySmall?.copyWith(color: AppColors.danger),
          ),
        FilledButton(
          onPressed: isStarting ? null : onOpenSignInPage,
          child: const Text(AppStrings.claudeSignInOpenPage),
        ),
      ],
    );
  }
}
