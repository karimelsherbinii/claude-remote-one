import 'package:injectable/injectable.dart';

import '../../../../core/network/hub_api_client.dart';
import '../../domain/entities/manager_event.dart';
import '../../domain/entities/manager_message.dart';
import '../models/manager_event_model.dart';

abstract interface class ManagerRemoteDataSource {
  Stream<ManagerEvent> sendMessage(ManagerMessage message);

  Future<void> resetConversation();
}

@LazySingleton(as: ManagerRemoteDataSource)
class HubManagerRemoteDataSource implements ManagerRemoteDataSource {
  final HubApiClient _hubApiClient;

  HubManagerRemoteDataSource(this._hubApiClient);

  @override
  Stream<ManagerEvent> sendMessage(ManagerMessage message) async* {
    final payload = {'text': message.text, 'channel': message.channel.name};
    await for (final serverSentEvent in _hubApiClient.postEventStream(
      '/api/chat',
      payload,
    )) {
      final event = ManagerEventModel.fromServerSentEvent(serverSentEvent);
      if (event != null) yield event;
    }
  }

  @override
  Future<void> resetConversation() =>
      _hubApiClient.postJson('/api/chat/reset', const {});
}
