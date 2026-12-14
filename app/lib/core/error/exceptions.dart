/// Low-level errors thrown by the data layer.
///
/// Data sources throw these; repositories catch them and convert them into
/// failures so the domain layer never sees transport-level detail.
class ServerException implements Exception {
  final String message;
  final int? statusCode;

  const ServerException({required this.message, this.statusCode});

  @override
  String toString() => 'ServerException($statusCode): $message';
}

class UnauthorizedException implements Exception {
  const UnauthorizedException();
}

class NetworkException implements Exception {
  final String message;

  const NetworkException(this.message);

  @override
  String toString() => 'NetworkException: $message';
}

class NotConfiguredException implements Exception {
  const NotConfiguredException();
}

class PermissionDeniedException implements Exception {
  const PermissionDeniedException();
}

class SpeechUnavailableException implements Exception {
  final String message;

  const SpeechUnavailableException(this.message);
}

class CacheException implements Exception {
  final String message;

  const CacheException(this.message);
}

class ParsingException implements Exception {
  final String message;

  const ParsingException(this.message);
}
