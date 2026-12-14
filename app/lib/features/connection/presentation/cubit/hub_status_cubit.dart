import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecases/usecase.dart';
import '../../domain/usecases/check_hub_status.dart';
import 'hub_status_state.dart';

/// Pings the hub when the settings open or the connection changes.
@injectable
class HubStatusCubit extends Cubit<HubStatusState> {
  final CheckHubStatus _checkHubStatus;

  HubStatusCubit(this._checkHubStatus) : super(const HubStatusChecking());

  Future<void> check() async {
    emit(const HubStatusChecking());
    final result = await _checkHubStatus(const NoParams());
    if (isClosed) return;
    emit(result.fold(HubStatusUnreachable.new, HubStatusReachable.new));
  }
}
