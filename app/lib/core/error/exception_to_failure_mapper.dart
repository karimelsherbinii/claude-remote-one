import 'exceptions.dart';
import 'failures.dart';

/// One place that turns a data-layer exception into a domain [Failure],
/// so every repository maps errors the same way.
Failure mapExceptionToFailure(Object error) {
  return switch (error) {
    UnauthorizedException() => const UnauthorizedFailure(),
    NotConfiguredException() => const NotConfiguredFailure(),
    NetworkException(:final message) => NetworkFailure(message),
    ServerException(:final message, :final statusCode) => ServerFailure(
      message,
      statusCode: statusCode,
    ),
    ParsingException(:final message) => ParsingFailure(message),
    CacheException(:final message) => CacheFailure(message),
    PermissionDeniedException() => const PermissionDeniedFailure(),
    SpeechUnavailableException(:final message) => SpeechUnavailableFailure(
      message,
    ),
    _ => UnknownFailure(error.toString()),
  };
}
