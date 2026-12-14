import '../constants/app_strings.dart';
import 'failures.dart';

/// A short sentence the owner can act on, for showing a [Failure] inline.
extension FailureUserMessage on Failure {
  String get userMessage => switch (this) {
    NotConfiguredFailure() => AppStrings.notConfiguredTitle,
    UnauthorizedFailure() => AppStrings.unauthorizedTitle,
    NetworkFailure() => AppStrings.hubUnreachableTitle,
    PermissionDeniedFailure() => AppStrings.voicePermissionDenied,
    SpeechUnavailableFailure(:final message) =>
      message == AppStrings.voiceNotHearing
          ? message
          : AppStrings.voiceUnavailable,
    _ => message,
  };
}
