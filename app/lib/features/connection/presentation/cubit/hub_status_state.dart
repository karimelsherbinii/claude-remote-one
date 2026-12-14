import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/hub_status.dart';

sealed class HubStatusState extends Equatable {
  const HubStatusState();

  @override
  List<Object?> get props => [];
}

class HubStatusChecking extends HubStatusState {
  const HubStatusChecking();
}

class HubStatusReachable extends HubStatusState {
  final HubStatus status;

  const HubStatusReachable(this.status);

  @override
  List<Object?> get props => [status];
}

class HubStatusUnreachable extends HubStatusState {
  final Failure failure;

  const HubStatusUnreachable(this.failure);

  @override
  List<Object?> get props => [failure];
}
