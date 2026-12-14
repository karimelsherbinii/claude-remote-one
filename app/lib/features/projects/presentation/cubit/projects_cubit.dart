import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecases/usecase.dart';
import '../../domain/usecases/get_projects.dart';
import 'projects_state.dart';

/// Loads the project list and keeps it fresh while the screen is open.
@injectable
class ProjectsCubit extends Cubit<ProjectsState> {
  static const Duration _refreshInterval = Duration(seconds: 20);

  final GetProjects _getProjects;
  Timer? _refreshTimer;

  ProjectsCubit(this._getProjects) : super(const ProjectsLoading());

  Future<void> start() async {
    await refresh();
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(
      _refreshInterval,
      (_) => refresh(silently: true),
    );
  }

  /// [silently] keeps the current list on screen while reloading.
  Future<void> refresh({bool silently = false}) async {
    if (!silently) emit(const ProjectsLoading());
    final result = await _getProjects(const NoParams());
    if (isClosed) return;
    result.fold((failure) {
      // A failed background refresh keeps the last good list.
      if (!silently || state is! ProjectsLoaded) emit(ProjectsFailed(failure));
    }, (projects) => emit(ProjectsLoaded(projects)));
  }

  @override
  Future<void> close() {
    _refreshTimer?.cancel();
    return super.close();
  }
}
