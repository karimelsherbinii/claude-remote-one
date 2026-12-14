import 'package:equatable/equatable.dart';

import 'project.dart';
import 'project_session.dart';

/// A session blocked on the owner (a permission prompt or a question).
class WaitingSession extends Equatable {
  final Project project;
  final ProjectSession session;

  const WaitingSession({required this.project, required this.session});

  @override
  List<Object?> get props => [project, session];
}
