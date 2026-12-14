import 'dart:convert';

import '../../../../core/error/exceptions.dart';
import '../../../../core/network/server_sent_event.dart';
import '../../domain/entities/manager_error_kind.dart';
import '../../domain/entities/manager_event.dart';

/// Turns one hub Server-Sent Event into a [ManagerEvent].
abstract final class ManagerEventModel {
  /// Returns null for events the app does not show (intermediate text blocks).
  static ManagerEvent? fromServerSentEvent(ServerSentEvent event) {
    final Map<String, dynamic> data;
    try {
      data = jsonDecode(event.data) as Map<String, dynamic>;
    } on FormatException catch (error) {
      throw ParsingException(error.message);
    }
    return switch (event.name) {
      'delta' => ManagerTextDelta(data['text'] as String? ?? ''),
      'tool' => ManagerToolActivity(data['name'] as String? ?? ''),
      'done' => ManagerReplyCompleted(
        text: data['text'] as String? ?? '',
        errorMessage: data['error'] as String?,
        errorKind: switch (data['errorKind']) {
          'signed_out' => ManagerErrorKind.signedOut,
          'usage_limit' => ManagerErrorKind.usageLimit,
          _ => null,
        },
      ),
      _ => null,
    };
  }
}
