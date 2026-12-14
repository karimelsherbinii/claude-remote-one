import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/network/cloudflare_access_credentials.dart';
import '../../../../core/network/hub_credentials.dart';

/// Keeps the hub address, token and Cloudflare Access service token in the
/// device keychain / keystore.
///
/// Development builds may pass `HUB_ADDRESS`, `HUB_TOKEN`,
/// `HUB_ACCESS_CLIENT_ID` and `HUB_ACCESS_CLIENT_SECRET` as dart defines;
/// each is used only while nothing has been saved for it.
abstract interface class HubConnectionLocalDataSource {
  Future<HubCredentials> readCredentials();

  Future<void> writeCredentials(HubCredentials credentials);
}

@LazySingleton(as: HubConnectionLocalDataSource)
class SecureStorageHubConnectionLocalDataSource
    implements HubConnectionLocalDataSource {
  static const String _addressKey = 'hub_address';
  static const String _tokenKey = 'hub_token';
  static const String _accessClientIdKey = 'hub_access_client_id';
  static const String _accessClientSecretKey = 'hub_access_client_secret';
  static const String _developmentAddress = String.fromEnvironment(
    'HUB_ADDRESS',
  );
  static const String _developmentToken = String.fromEnvironment('HUB_TOKEN');
  static const String _developmentAccessClientId = String.fromEnvironment(
    'HUB_ACCESS_CLIENT_ID',
  );
  static const String _developmentAccessClientSecret = String.fromEnvironment(
    'HUB_ACCESS_CLIENT_SECRET',
  );

  final FlutterSecureStorage _secureStorage;

  SecureStorageHubConnectionLocalDataSource(this._secureStorage);

  @override
  Future<HubCredentials> readCredentials() async {
    final String? address;
    final String? token;
    final String? accessClientId;
    final String? accessClientSecret;
    try {
      address = await _readOr(_addressKey, _developmentAddress);
      token = await _readOr(_tokenKey, _developmentToken);
      accessClientId = await _readOr(
        _accessClientIdKey,
        _developmentAccessClientId,
      );
      accessClientSecret = await _readOr(
        _accessClientSecretKey,
        _developmentAccessClientSecret,
      );
    } catch (error) {
      throw CacheException(error.toString());
    }
    final baseUri = address == null ? null : Uri.tryParse(address);
    if (baseUri == null || token == null) throw const NotConfiguredException();
    return HubCredentials(
      baseUri: baseUri,
      token: token,
      cloudflareAccess: accessClientId == null || accessClientSecret == null
          ? null
          : CloudflareAccessCredentials(
              clientId: accessClientId,
              clientSecret: accessClientSecret,
            ),
    );
  }

  @override
  Future<void> writeCredentials(HubCredentials credentials) async {
    try {
      await _secureStorage.write(
        key: _addressKey,
        value: credentials.baseUri.toString(),
      );
      await _secureStorage.write(key: _tokenKey, value: credentials.token);
      final access = credentials.cloudflareAccess;
      if (access == null) {
        await _secureStorage.delete(key: _accessClientIdKey);
        await _secureStorage.delete(key: _accessClientSecretKey);
      } else {
        await _secureStorage.write(
          key: _accessClientIdKey,
          value: access.clientId,
        );
        await _secureStorage.write(
          key: _accessClientSecretKey,
          value: access.clientSecret,
        );
      }
    } catch (error) {
      throw CacheException(error.toString());
    }
  }

  Future<String?> _readOr(String key, String developmentValue) async =>
      await _secureStorage.read(key: key) ?? _nullIfEmpty(developmentValue);

  static String? _nullIfEmpty(String value) => value.isEmpty ? null : value;
}
