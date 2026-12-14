import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/default_content_text.dart';
import '../../../../core/widgets/default_section_label.dart';
import '../../../../core/widgets/default_surface_card.dart';
import '../cubit/claude_sign_in_cubit.dart';
import '../cubit/claude_sign_in_state.dart';

/// Settings: which Claude account the manager runs on, and a way to switch.
/// Expects a [ClaudeSignInCubit] above it.
class ClaudeAccountSection extends StatelessWidget {
  final VoidCallback onSwitchAccount;

  const ClaudeAccountSection({super.key, required this.onSwitchAccount});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.medium - AppSpacing.hairline,
      children: [
        const DefaultSectionLabel(text: AppStrings.claudeAccountSection),
        DefaultSurfaceCard(
          child: BlocBuilder<ClaudeSignInCubit, ClaudeSignInState>(
            builder: (context, state) {
              final account = state.account;
              final email = account?.email;
              final organization = account?.organization;
              final plan = account?.subscription;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.medium,
                children: [
                  DefaultContentText(
                    account?.isSignedIn == true && email != null
                        ? email
                        : AppStrings.claudeAccountSignedOut,
                    style: textTheme.bodyLarge,
                  ),
                  if (organization != null && plan != null)
                    Text(
                      AppStrings.claudeAccountPlan(organization, plan),
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  OutlinedButton(
                    onPressed: onSwitchAccount,
                    child: const Text(AppStrings.switchClaudeAccount),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
