import 'package:injectable/injectable.dart';

import '../../../../core/network/hub_credentials.dart';
import '../../../../core/network/hub_credentials_provider.dart';
import '../datasources/hub_connection_local_data_source.dart';

/// Feeds the saved connection to the core network client.
@LazySingleton(as: HubCredentialsProvider)
class StoredHubCredentialsProvider implements HubCredentialsProvider {
  final HubConnectionLocalDataSource _localDataSource;

  StoredHubCredentialsProvider(this._localDataSource);

  @override
  Future<HubCredentials> readCredentials() =>
      _localDataSource.readCredentials();
}
