import '../../domain/entities/claude_account.dart';

/// Reads the hub's account answer (`GET /api/account`, sign-in result).
abstract final class ClaudeAccountModel {
  static ClaudeAccount fromJson(Map<String, dynamic> json) => ClaudeAccount(
    isSignedIn: json['loggedIn'] == true,
    email: json['email'] as String?,
    organization: json['organization'] as String?,
    subscription: json['subscription'] as String?,
  );
}
