import 'hub_credentials.dart';

/// Supplies the saved hub address and token to the network layer.
///
/// Core depends on this contract; the connection feature implements it,
/// so core never reaches into a feature.
abstract interface class HubCredentialsProvider {
  /// Throws a not-configured exception when nothing has been saved yet.
  Future<HubCredentials> readCredentials();
}
