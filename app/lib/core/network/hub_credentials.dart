import 'package:equatable/equatable.dart';

import 'cloudflare_access_credentials.dart';

/// Where the hub lives, the token that opens it, and, when the hub is reached
/// through Cloudflare Access, the service token that gets past Access.
class HubCredentials extends Equatable {
  final Uri baseUri;
  final String token;
  final CloudflareAccessCredentials? cloudflareAccess;

  const HubCredentials({
    required this.baseUri,
    required this.token,
    this.cloudflareAccess,
  });

  @override
  List<Object?> get props => [baseUri, token, cloudflareAccess];
}
