import 'package:command_center/core/constants/app_strings.dart';
import 'package:command_center/core/error/failures.dart';
import 'package:command_center/features/claude_account/domain/entities/claude_account.dart';
import 'package:command_center/features/claude_account/domain/repositories/claude_account_repository.dart';
import 'package:command_center/features/claude_account/domain/usecases/cancel_claude_sign_in.dart';
import 'package:command_center/features/claude_account/domain/usecases/complete_claude_sign_in.dart';
import 'package:command_center/features/claude_account/domain/usecases/get_claude_account.dart';
import 'package:command_center/features/claude_account/domain/usecases/start_claude_sign_in.dart';
import 'package:command_center/features/claude_account/presentation/cubit/claude_sign_in_cubit.dart';
import 'package:command_center/features/claude_account/presentation/cubit/claude_sign_in_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

const ahmed = ClaudeAccount(isSignedIn: true, email: 'ahmed@example.com');
const sam = ClaudeAccount(isSignedIn: true, email: 'sam@example.com');
final page = Uri.parse('https://claude.ai/oauth/authorize?code=true');

class ScriptedClaudeAccountRepository implements ClaudeAccountRepository {
  final String acceptedCode;
  int cancelled = 0;

  ScriptedClaudeAccountRepository({this.acceptedCode = 'good#code'});

  @override
  Future<Either<Failure, ClaudeAccount>> getAccount() async =>
      const Right(ahmed);

  @override
  Future<Either<Failure, Uri>> startSignIn() async => Right(page);

  @override
  Future<Either<Failure, ClaudeAccount>> completeSignIn(String code) async =>
      code == acceptedCode
      ? const Right(sam)
      : const Left(ValidationFailure(AppStrings.claudeSignInCodeRejected));

  @override
  Future<Either<Failure, Unit>> cancelSignIn() async {
    cancelled++;
    return const Right(unit);
  }
}

ClaudeSignInCubit cubitWith(ClaudeAccountRepository repository) =>
    ClaudeSignInCubit(
      GetClaudeAccount(repository),
      StartClaudeSignIn(repository),
      CompleteClaudeSignIn(repository),
      CancelClaudeSignIn(repository),
    );

void main() {
  test(
    'shows the account, opens the page, and signs in with the code',
    () async {
      final cubit = cubitWith(ScriptedClaudeAccountRepository());
      await cubit.loadAccount();
      expect(cubit.state.account, ahmed);

      await cubit.startSignIn();
      expect(cubit.state, isA<ClaudeSignInAwaitingCode>());
      expect((cubit.state as ClaudeSignInAwaitingCode).signInPage, page);

      await cubit.submitCode('  good#code ');
      expect(cubit.state, const ClaudeSignInCompleted(account: sam));
      await cubit.close();
    },
  );

  test('a wrong code keeps the form open with a message', () async {
    final cubit = cubitWith(ScriptedClaudeAccountRepository());
    await cubit.startSignIn();
    await cubit.submitCode('half');

    final state = cubit.state as ClaudeSignInAwaitingCode;
    expect(state.errorMessage, AppStrings.claudeSignInCodeRejected);
    expect(state.isSubmitting, isFalse);
    await cubit.close();
  });

  test('closing before finishing cancels the sign-in on the Mac', () async {
    final repository = ScriptedClaudeAccountRepository();
    final cubit = cubitWith(repository);
    await cubit.startSignIn();
    await cubit.close();
    expect(repository.cancelled, 1);
  });
}
