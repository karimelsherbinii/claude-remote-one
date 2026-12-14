import 'package:injectable/injectable.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/network/hub_api_client.dart';
import '../../domain/entities/claude_account.dart';
import '../models/claude_account_model.dart';

abstract interface class ClaudeAccountRemoteDataSource {
  Future<ClaudeAccount> getAccount();

  Future<Uri> startSignIn();

  Future<ClaudeAccount> completeSignIn(String code);

  Future<void> cancelSignIn();
}

@LazySingleton(as: ClaudeAccountRemoteDataSource)
class HubClaudeAccountRemoteDataSource
    implements ClaudeAccountRemoteDataSource {
  final HubApiClient _hubApiClient;

  HubClaudeAccountRemoteDataSource(this._hubApiClient);

  @override
  Future<ClaudeAccount> getAccount() async =>
      ClaudeAccountModel.fromJson(await _hubApiClient.getJson('/api/account'));

  @override
  Future<Uri> startSignIn() async {
    final answer = await _hubApiClient.postJson(
      '/api/account/sign-in',
      const {},
    );
    final url = Uri.tryParse('${answer['url']}');
    if (url == null || url.scheme != 'https') {
      throw const ParsingException('The hub sent no sign-in link');
    }
    return url;
  }

  @override
  Future<ClaudeAccount> completeSignIn(String code) async =>
      ClaudeAccountModel.fromJson(
        await _hubApiClient.postJson('/api/account/sign-in/code', {
          'code': code,
        }),
      );

  @override
  Future<void> cancelSignIn() =>
      _hubApiClient.postJson('/api/account/sign-in/cancel', const {});
}
