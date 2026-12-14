import 'package:equatable/equatable.dart';

/// Cloudflare Access service token that lets the app through the tunnel's
/// Access application before the request reaches the hub.
class CloudflareAccessCredentials extends Equatable {
  final String clientId;
  final String clientSecret;

  const CloudflareAccessCredentials({
    required this.clientId,
    required this.clientSecret,
  });

  Map<String, String> get headers => {
    'CF-Access-Client-Id': clientId,
    'CF-Access-Client-Secret': clientSecret,
  };

  @override
  List<Object?> get props => [clientId, clientSecret];
}
