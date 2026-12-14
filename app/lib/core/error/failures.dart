import 'package:equatable/equatable.dart';

/// Errors the domain layer speaks in.
///
/// Anything the presentation layer needs to react to is expressed as a
/// [Failure]; exceptions never cross the repository boundary.
sealed class Failure extends Equatable {
  final String message;

  const Failure(this.message);

  @override
  List<Object?> get props => [message];
}

/// The hub answered with an error status.
class ServerFailure extends Failure {
  final int? statusCode;

  const ServerFailure(super.message, {this.statusCode});

  @override
  List<Object?> get props => [message, statusCode];
}

/// The hub token is missing or was rejected.
class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure([super.message = 'Hub token is missing or wrong']);
}

/// The hub could not be reached (Mac asleep, tunnel down, no internet).
class NetworkFailure extends Failure {
  const NetworkFailure([super.message = 'Cannot reach the hub']);
}

/// No hub address or token has been saved yet.
class NotConfiguredFailure extends Failure {
  const NotConfiguredFailure([super.message = 'Hub connection is not set up']);
}

/// Input that the domain rejects before anything is sent.
class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

/// The microphone or speech recognition permission was refused.
class PermissionDeniedFailure extends Failure {
  const PermissionDeniedFailure([
    super.message = 'Microphone or speech permission denied',
  ]);
}

/// Speech recognition or text-to-speech is not available on this device.
class SpeechUnavailableFailure extends Failure {
  const SpeechUnavailableFailure(super.message);
}

class CacheFailure extends Failure {
  const CacheFailure([super.message = 'Local storage error']);
}

class ParsingFailure extends Failure {
  const ParsingFailure([super.message = 'Unexpected response format']);
}

class UnknownFailure extends Failure {
  const UnknownFailure([super.message = 'Something went wrong']);
}
