import 'package:equatable/equatable.dart';

import 'manager_error_kind.dart';

/// Something the manager did while answering one message.
sealed class ManagerEvent extends Equatable {
  const ManagerEvent();

  @override
  List<Object?> get props => [];
}

/// A few more words of the reply.
class ManagerTextDelta extends ManagerEvent {
  final String text;

  const ManagerTextDelta(this.text);

  @override
  List<Object?> get props => [text];
}

/// The manager started using a tool (reading a project, messaging a session…).
class ManagerToolActivity extends ManagerEvent {
  final String toolName;

  const ManagerToolActivity(this.toolName);

  @override
  List<Object?> get props => [toolName];
}

/// The reply is finished. [text] is the final answer.
class ManagerReplyCompleted extends ManagerEvent {
  final String text;
  final String? errorMessage;

  /// Set when signing Claude in on the Mac would fix the failure.
  final ManagerErrorKind? errorKind;

  const ManagerReplyCompleted({
    required this.text,
    this.errorMessage,
    this.errorKind,
  });

  bool get failed => errorMessage != null;

  @override
  List<Object?> get props => [text, errorMessage, errorKind];
}
