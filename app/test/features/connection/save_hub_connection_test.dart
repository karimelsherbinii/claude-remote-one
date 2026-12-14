import 'package:command_center/core/error/failures.dart';
import 'package:command_center/core/network/cloudflare_access_credentials.dart';
import 'package:command_center/core/network/hub_credentials.dart';
import 'package:command_center/features/connection/domain/repositories/hub_connection_repository.dart';
import 'package:command_center/features/connection/domain/usecases/save_hub_connection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

class RecordingHubConnectionRepository implements HubConnectionRepository {
  HubCredentials? saved;

  RecordingHubConnectionRepository({this.saved});

  @override
  Future<Either<Failure, HubCredentials>> getSavedConnection() async =>
      saved == null ? const Left(NotConfiguredFailure()) : Right(saved!);

  @override
  Future<Either<Failure, Unit>> saveConnection(
    HubCredentials credentials,
  ) async {
    saved = credentials;
    return const Right(unit);
  }
}

void main() {
  late RecordingHubConnectionRepository repository;
  late SaveHubConnection saveHubConnection;

  setUp(() {
    repository = RecordingHubConnectionRepository();
    saveHubConnection = SaveHubConnection(repository);
  });

  test('rejects an address without http or https', () async {
    final result = await saveHubConnection(
      const SaveHubConnectionParams(address: 'agent.example.com', token: 'abc'),
    );
    expect(result.isLeft(), isTrue);
    expect(repository.saved, isNull);
  });

  test('rejects an empty token', () async {
    final result = await saveHubConnection(
      const SaveHubConnectionParams(
        address: 'https://agent.example.com',
        token: '  ',
      ),
    );
    expect(result.getLeft().toNullable(), isA<ValidationFailure>());
  });

  test('saves trimmed values and drops any path from the address', () async {
    final result = await saveHubConnection(
      const SaveHubConnectionParams(
        address: ' https://agent.example.com/api ',
        token: ' secret ',
      ),
    );
    expect(result.isRight(), isTrue);
    expect(repository.saved?.baseUri.toString(), 'https://agent.example.com');
    expect(repository.saved?.token, 'secret');
  });

  group('with a saved connection', () {
    const savedAccess = CloudflareAccessCredentials(
      clientId: 'saved-id',
      clientSecret: 'saved-secret',
    );

    setUp(() {
      repository = RecordingHubConnectionRepository(
        saved: HubCredentials(
          baseUri: Uri.parse('http://127.0.0.1:8787'),
          token: 'saved-token',
          cloudflareAccess: savedAccess,
        ),
      );
      saveHubConnection = SaveHubConnection(repository);
    });

    test('empty secret fields keep the saved token and Access keys', () async {
      final result = await saveHubConnection(
        const SaveHubConnectionParams(
          address: 'https://agent.example.com',
          token: '',
        ),
      );
      expect(result.isRight(), isTrue);
      expect(repository.saved?.baseUri.toString(), 'https://agent.example.com');
      expect(repository.saved?.token, 'saved-token');
      expect(repository.saved?.cloudflareAccess, savedAccess);
    });

    test('typed Access keys replace the saved ones', () async {
      await saveHubConnection(
        const SaveHubConnectionParams(
          address: 'https://agent.example.com',
          token: '',
          accessClientId: ' new-id ',
          accessClientSecret: ' new-secret ',
        ),
      );
      expect(
        repository.saved?.cloudflareAccess,
        const CloudflareAccessCredentials(
          clientId: 'new-id',
          clientSecret: 'new-secret',
        ),
      );
    });

    test('rejects only one of the two Access keys', () async {
      final previous = repository.saved;
      final result = await saveHubConnection(
        const SaveHubConnectionParams(
          address: 'https://agent.example.com',
          token: '',
          accessClientId: 'new-id',
        ),
      );
      expect(result.getLeft().toNullable(), isA<ValidationFailure>());
      expect(repository.saved, previous);
    });
  });

  test('Access keys travel as Cloudflare service-token headers', () {
    const access = CloudflareAccessCredentials(
      clientId: 'id',
      clientSecret: 'secret',
    );
    expect(access.headers, {
      'CF-Access-Client-Id': 'id',
      'CF-Access-Client-Secret': 'secret',
    });
  });
}
