import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/network/hub_credentials.dart';
import '../../../../core/usecases/usecase.dart';
import '../../domain/usecases/get_saved_hub_connection.dart';
import '../../domain/usecases/save_hub_connection.dart';
import 'connection_settings_state.dart';

@injectable
class ConnectionSettingsCubit extends Cubit<ConnectionSettingsState> {
  final GetSavedHubConnection _getSavedHubConnection;
  final SaveHubConnection _saveHubConnection;

  ConnectionSettingsCubit(this._getSavedHubConnection, this._saveHubConnection)
    : super(const ConnectionSettingsState());

  Future<void> load() async {
    final result = await _getSavedHubConnection(const NoParams());
    emit(
      result.fold(
        (_) => state.copyWith(status: ConnectionSettingsStatus.editing),
        (credentials) => _withSaved(
          credentials,
          status: ConnectionSettingsStatus.editing,
        ),
      ),
    );
  }

  Future<void> save(SaveHubConnectionParams params) async {
    emit(state.copyWith(status: ConnectionSettingsStatus.saving));
    final result = await _saveHubConnection(params);
    if (result.isLeft()) {
      emit(
        state.copyWith(
          status: ConnectionSettingsStatus.editing,
          failure: result.getLeft().toNullable(),
        ),
      );
      return;
    }
    final saved = await _getSavedHubConnection(const NoParams());
    emit(
      saved.fold(
        (failure) => state.copyWith(
          status: ConnectionSettingsStatus.editing,
          failure: failure,
        ),
        (credentials) =>
            _withSaved(credentials, status: ConnectionSettingsStatus.saved),
      ),
    );
  }

  ConnectionSettingsState _withSaved(
    HubCredentials credentials, {
    required ConnectionSettingsStatus status,
  }) => state.copyWith(
    status: status,
    savedAddress: credentials.baseUri.toString(),
    hasSavedToken: true,
    hasSavedCloudflareAccess: credentials.cloudflareAccess != null,
  );
}
