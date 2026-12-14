import 'package:equatable/equatable.dart';

enum CallSpeaker { owner, manager }

/// One thing said during the call, kept for the Mac transcript.
class CallTurn extends Equatable {
  final CallSpeaker speaker;
  final String text;

  /// How far into the call it was said.
  final Duration elapsed;

  /// Tools the manager used to answer; empty for the owner's turns.
  final List<String> toolNames;

  const CallTurn({
    required this.speaker,
    required this.text,
    required this.elapsed,
    this.toolNames = const [],
  });

  @override
  List<Object?> get props => [speaker, text, elapsed, toolNames];
}
