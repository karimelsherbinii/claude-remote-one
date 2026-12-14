import 'package:flutter/material.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/claude_account.dart';

/// Last step: which account the manager runs on now.
class ClaudeSignInDoneView extends StatelessWidget {
  final ClaudeAccount account;
  final VoidCallback onClose;

  const ClaudeSignInDoneView({
    super.key,
    required this.account,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.medium,
      children: [
        Text(
          AppStrings.claudeSignInDone(account.email ?? ''),
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        FilledButton(onPressed: onClose, child: const Text(AppStrings.done)),
      ],
    );
  }
}
