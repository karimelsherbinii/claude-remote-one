import 'dart:typed_data';

import 'package:injectable/injectable.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/network/hub_api_client.dart';
import '../../domain/entities/manager_update.dart';
import '../models/manager_update_model.dart';

abstract interface class ManagerUpdatesRemoteDataSource {
  Future<List<ManagerUpdate>> getUpdates({required int after});

  Future<Uint8List> downloadVoiceNote(int updateId);
}

@LazySingleton(as: ManagerUpdatesRemoteDataSource)
class HubManagerUpdatesRemoteDataSource
    implements ManagerUpdatesRemoteDataSource {
  final HubApiClient _hubApiClient;

  HubManagerUpdatesRemoteDataSource(this._hubApiClient);

  @override
  Future<List<ManagerUpdate>> getUpdates({required int after}) async {
    final answer = await _hubApiClient.getJson(
      '/api/updates',
      queryParameters: {'after': '$after'},
    );
    final updates = answer['updates'];
    if (updates is! List) {
      throw const ParsingException('Expected a list of updates');
    }
    return [
      for (final update in updates)
        ManagerUpdateModel.fromJson(update as Map<String, dynamic>),
    ];
  }

  @override
  Future<Uint8List> downloadVoiceNote(int updateId) =>
      _hubApiClient.getBytes('/api/updates/$updateId/voice-note');
}
