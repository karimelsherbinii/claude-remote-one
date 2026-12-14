import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:injectable/injectable.dart';

@module
abstract class SecureStorageModule {
  /// The macOS data-protection keychain needs a signed keychain-access-groups
  /// entitlement; without it every write fails with -34018. The login
  /// (file-based) keychain works for sandboxed and unsigned builds alike.
  @lazySingleton
  FlutterSecureStorage get secureStorage => const FlutterSecureStorage(
    mOptions: MacOsOptions(usesDataProtectionKeychain: false),
  );
}
