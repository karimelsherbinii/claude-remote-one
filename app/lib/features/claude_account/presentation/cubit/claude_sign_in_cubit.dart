import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/failure_user_message.dart';
import '../../../../core/usecases/usecase.dart';
import '../../domain/usecases/cancel_claude_sign_in.dart';
import '../../domain/usecases/complete_claude_sign_in.dart';
import '../../domain/usecases/get_claude_account.dart';
import '../../domain/usecases/start_claude_sign_in.dart';
import 'claude_sign_in_state.dart';

/// Shows which Claude account the manager uses and signs the Mac in with
/// another one: the hub runs `claude auth login`, the owner opens the page on
/// their phone, signs in, and pastes back the code Claude shows.
@injectable
class ClaudeSignInCubit extends Cubit<ClaudeSignInState> {
  final GetClaudeAccount _getClaudeAccount;
  final StartClaudeSignIn _startClaudeSignIn;
  final CompleteClaudeSignIn _completeClaudeSignIn;
  final CancelClaudeSignIn _cancelClaudeSignIn;

  ClaudeSignInCubit(
    this._getClaudeAccount,
    this._startClaudeSignIn,
    this._completeClaudeSignIn,
    this._cancelClaudeSignIn,
  ) : super(const ClaudeSignInReady());

  Future<void> loadAccount() async {
    final result = await _getClaudeAccount(const NoParams());
    if (isClosed) return;
    result.fold((_) {}, (account) {
      if (state is ClaudeSignInReady) {
        emit(ClaudeSignInReady(account: account));
      }
    });
  }

  /// Asks the hub for Claude's sign-in page; the page opens it.
  Future<void> startSignIn() async {
    emit(ClaudeSignInStarting(account: state.account));
    final result = await _startClaudeSignIn(const NoParams());
    if (isClosed) return;
    emit(
      result.fold(
        (failure) => ClaudeSignInReady(
          account: state.account,
          errorMessage: failure.userMessage,
        ),
        (page) =>
            ClaudeSignInAwaitingCode(account: state.account, signInPage: page),
      ),
    );
  }

  Future<void> submitCode(String code) async {
    final current = state;
    if (current is! ClaudeSignInAwaitingCode || current.isSubmitting) return;
    if (code.trim().isEmpty) return;
    emit(
      ClaudeSignInAwaitingCode(
        account: current.account,
        signInPage: current.signInPage,
        isSubmitting: true,
      ),
    );
    final result = await _completeClaudeSignIn(code.trim());
    if (isClosed) return;
    emit(
      result.fold(
        (failure) => ClaudeSignInAwaitingCode(
          account: current.account,
          signInPage: current.signInPage,
          errorMessage: failure.userMessage,
        ),
        (account) => ClaudeSignInCompleted(account: account),
      ),
    );
  }

  /// Drops an unfinished sign-in on the Mac (the sheet was closed).
  @override
  Future<void> close() async {
    if (state is ClaudeSignInAwaitingCode || state is ClaudeSignInStarting) {
      await _cancelClaudeSignIn(const NoParams());
    }
    return super.close();
  }
}
