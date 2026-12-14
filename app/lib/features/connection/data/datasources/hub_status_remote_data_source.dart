import 'package:injectable/injectable.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/network/hub_api_client.dart';
import '../../domain/entities/hub_status.dart';

abstract interface class HubStatusRemoteDataSource {
  Future<HubStatus> fetchStatus();
}

@LazySingleton(as: HubStatusRemoteDataSource)
class HubHealthRemoteDataSource implements HubStatusRemoteDataSource {
  final HubApiClient _hubApiClient;

  HubHealthRemoteDataSource(this._hubApiClient);

  @override
  Future<HubStatus> fetchStatus() async {
    final stopwatch = Stopwatch()..start();
    final json = await _hubApiClient.getJson('/api/health');
    stopwatch.stop();
    final speech = json['speech'];
    if (speech != null && speech is! String) {
      throw ParsingException('speech is ${speech.runtimeType}');
    }
    return HubStatus(responseTime: stopwatch.elapsed, speechVoice: speech);
  }
}
