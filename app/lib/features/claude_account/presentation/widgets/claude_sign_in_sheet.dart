import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/default_activity_spinner.dart';
import '../cubit/claude_sign_in_cubit.dart';
import '../cubit/claude_sign_in_state.dart';
import 'claude_sign_in_code_form.dart';
import 'claude_sign_in_done_view.dart';
import 'claude_sign_in_intro.dart';

/// Signs the Mac's Claude in with another account, from any device. Expects
/// a [ClaudeSignInCubit] above it.
class ClaudeSignInSheet extends StatelessWidget {
  const ClaudeSignInSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ClaudeSignInCubit>();
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screenEdge,
          AppSpacing.large,
          AppSpacing.screenEdge,
          AppSpacing.large + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: BlocConsumer<ClaudeSignInCubit, ClaudeSignInState>(
          listenWhen: (previous, current) =>
              current is ClaudeSignInAwaitingCode &&
              previous is! ClaudeSignInAwaitingCode,
          listener: (context, state) =>
              _openPage((state as ClaudeSignInAwaitingCode).signInPage),
          builder: (context, state) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.large,
            children: [
              Text(
                AppStrings.claudeSignInTitle,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              switch (state) {
                ClaudeSignInReady(:final account, :final errorMessage) =>
                  ClaudeSignInIntro(
                    account: account,
                    isStarting: false,
                    errorMessage: errorMessage,
                    onOpenSignInPage: cubit.startSignIn,
                  ),
                ClaudeSignInStarting() => const Center(
                  child: DefaultActivitySpinner(),
                ),
                ClaudeSignInAwaitingCode(
                  :final signInPage,
                  :final isSubmitting,
                  :final errorMessage,
                ) =>
                  ClaudeSignInCodeForm(
                    isSubmitting: isSubmitting,
                    errorMessage: errorMessage,
                    onSubmit: cubit.submitCode,
                    onReopenSignInPage: () => _openPage(signInPage),
                  ),
                ClaudeSignInCompleted(:final account) => ClaudeSignInDoneView(
                  account: account!,
                  onClose: () => Navigator.of(context).maybePop(),
                ),
              },
            ],
          ),
        ),
      ),
    );
  }

  static Future<void> _openPage(Uri page) =>
      launchUrl(page, mode: LaunchMode.externalApplication);
}
