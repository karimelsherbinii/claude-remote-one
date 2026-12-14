import 'package:flutter/material.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_sizes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/default_labeled_field.dart';

/// Second step: paste the code Claude showed after signing in.
class ClaudeSignInCodeForm extends StatefulWidget {
  final bool isSubmitting;
  final String? errorMessage;
  final ValueChanged<String> onSubmit;
  final VoidCallback onReopenSignInPage;

  const ClaudeSignInCodeForm({
    super.key,
    required this.isSubmitting,
    required this.errorMessage,
    required this.onSubmit,
    required this.onReopenSignInPage,
  });

  @override
  State<ClaudeSignInCodeForm> createState() => _ClaudeSignInCodeFormState();
}

class _ClaudeSignInCodeFormState extends State<ClaudeSignInCodeForm> {
  final TextEditingController _codeController = TextEditingController();

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final errorMessage = widget.errorMessage;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.medium,
      children: [
        Text(
          AppStrings.claudeSignInExplanation,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        DefaultLabeledField(
          label: AppStrings.claudeSignInCodeLabel,
          field: TextField(
            controller: _codeController,
            autofocus: true,
            textDirection: TextDirection.ltr,
            autocorrect: false,
            enableSuggestions: false,
            style: Theme.of(context).textTheme.bodyLarge,
            onSubmitted: widget.onSubmit,
            decoration: InputDecoration(
              constraints: BoxConstraints(minHeight: AppSizes.fieldHeight),
            ),
          ),
        ),
        if (errorMessage != null)
          Text(
            errorMessage,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: AppColors.danger),
          ),
        FilledButton(
          onPressed: widget.isSubmitting
              ? null
              : () => widget.onSubmit(_codeController.text),
          child: const Text(AppStrings.claudeSignInConfirm),
        ),
        TextButton(
          onPressed: widget.onReopenSignInPage,
          child: const Text(AppStrings.claudeSignInReopenPage),
        ),
      ],
    );
  }
}
