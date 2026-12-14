import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/usecases/usecase.dart';
import '../../domain/usecases/get_assistant_name.dart';

/// The manager's name, shown wherever the app says who the owner talks to.
/// Starts as "المدير" and follows the hub when the owner renames it.
@lazySingleton
class AssistantNameCubit extends Cubit<String> {
  final GetAssistantName _getAssistantName;
  static const Duration _refreshInterval = Duration(seconds: 15);
  Timer? _refreshTimer;

  AssistantNameCubit(this._getAssistantName)
    : super(AppStrings.defaultAssistantName);

  void watch() {
    _refreshTimer?.cancel();
    refresh();
    _refreshTimer = Timer.periodic(_refreshInterval, (_) => refresh());
  }

  Future<void> refresh() async {
    final result = await _getAssistantName(const NoParams());
    if (isClosed) return;
    // Offline keeps the last known name.
    result.fold((_) {}, emit);
  }

  @override
  Future<void> close() {
    _refreshTimer?.cancel();
    return super.close();
  }
}
