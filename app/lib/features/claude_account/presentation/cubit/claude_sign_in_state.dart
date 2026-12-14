import 'package:equatable/equatable.dart';

import '../../domain/entities/claude_account.dart';

/// Signing the Mac's `claude` in with another account, step by step.
sealed class ClaudeSignInState extends Equatable {
  /// The account currently signed in, when known.
  final ClaudeAccount? account;

  const ClaudeSignInState({this.account});

  @override
  List<Object?> get props => [account];
}

/// Nothing started yet: explain, then offer to open Claude's page.
class ClaudeSignInReady extends ClaudeSignInState {
  final String? errorMessage;

  const ClaudeSignInReady({super.account, this.errorMessage});

  @override
  List<Object?> get props => [account, errorMessage];
}

/// The hub is starting `claude auth login`.
class ClaudeSignInStarting extends ClaudeSignInState {
  const ClaudeSignInStarting({super.account});
}

/// Claude's page is open; waiting for the owner to paste the code it shows.
class ClaudeSignInAwaitingCode extends ClaudeSignInState {
  final Uri signInPage;
  final bool isSubmitting;
  final String? errorMessage;

  const ClaudeSignInAwaitingCode({
    super.account,
    required this.signInPage,
    this.isSubmitting = false,
    this.errorMessage,
  });

  @override
  List<Object?> get props => [account, signInPage, isSubmitting, errorMessage];
}

/// Signed in; [account] is the new one.
class ClaudeSignInCompleted extends ClaudeSignInState {
  const ClaudeSignInCompleted({required ClaudeAccount super.account});
}
