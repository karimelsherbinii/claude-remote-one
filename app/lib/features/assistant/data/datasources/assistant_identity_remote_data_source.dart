import 'package:injectable/injectable.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/network/hub_api_client.dart';

abstract interface class AssistantIdentityRemoteDataSource {
  Future<String> getName();
}

@LazySingleton(as: AssistantIdentityRemoteDataSource)
class HubAssistantIdentityRemoteDataSource
    implements AssistantIdentityRemoteDataSource {
  final HubApiClient _hubApiClient;

  HubAssistantIdentityRemoteDataSource(this._hubApiClient);

  @override
  Future<String> getName() async {
    final name = (await _hubApiClient.getJson('/api/assistant'))['name'];
    if (name is! String || name.trim().isEmpty) {
      throw const ParsingException('The hub sent no assistant name');
    }
    return name.trim();
  }
}
