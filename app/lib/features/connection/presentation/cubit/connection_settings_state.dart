import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';

enum ConnectionSettingsStatus { loading, editing, saving, saved }

class ConnectionSettingsState extends Equatable {
  final ConnectionSettingsStatus status;
  final String savedAddress;
  final bool hasSavedToken;
  final bool hasSavedCloudflareAccess;
  final Failure? failure;

  const ConnectionSettingsState({
    this.status = ConnectionSettingsStatus.loading,
    this.savedAddress = '',
    this.hasSavedToken = false,
    this.hasSavedCloudflareAccess = false,
    this.failure,
  });

  ConnectionSettingsState copyWith({
    ConnectionSettingsStatus? status,
    String? savedAddress,
    bool? hasSavedToken,
    bool? hasSavedCloudflareAccess,
    Failure? failure,
  }) {
    return ConnectionSettingsState(
      status: status ?? this.status,
      savedAddress: savedAddress ?? this.savedAddress,
      hasSavedToken: hasSavedToken ?? this.hasSavedToken,
      hasSavedCloudflareAccess:
          hasSavedCloudflareAccess ?? this.hasSavedCloudflareAccess,
      failure: failure,
    );
  }

  @override
  List<Object?> get props => [
    status,
    savedAddress,
    hasSavedToken,
    hasSavedCloudflareAccess,
    failure,
  ];
}
