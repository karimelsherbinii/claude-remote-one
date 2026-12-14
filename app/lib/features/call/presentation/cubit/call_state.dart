import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/call_phase.dart';
import '../../domain/entities/call_turn.dart';

class CallState extends Equatable {
  final bool isCallActive;
  final bool isMuted;
  final CallPhase phase;

  /// What the owner is saying (live) or last said.
  final String heardText;

  /// The manager's last spoken answer.
  final String replyText;

  /// Microphone loudness 0..1 while listening.
  final double soundLevel;

  final Failure? failure;

  /// When the call started; drives the timer.
  final DateTime? startedAt;

  /// Tools the manager used for the current answer, in order.
  final List<String> toolNames;

  /// Everything said in this call, oldest first.
  final List<CallTurn> transcript;

  const CallState({
    this.isCallActive = false,
    this.isMuted = false,
    this.phase = CallPhase.idle,
    this.heardText = '',
    this.replyText = '',
    this.soundLevel = 0,
    this.failure,
    this.startedAt,
    this.toolNames = const [],
    this.transcript = const [],
  });

  CallState copyWith({
    bool? isCallActive,
    bool? isMuted,
    CallPhase? phase,
    String? heardText,
    String? replyText,
    double? soundLevel,
    Failure? failure,
    DateTime? startedAt,
    List<String>? toolNames,
    List<CallTurn>? transcript,
  }) {
    return CallState(
      isCallActive: isCallActive ?? this.isCallActive,
      isMuted: isMuted ?? this.isMuted,
      phase: phase ?? this.phase,
      heardText: heardText ?? this.heardText,
      replyText: replyText ?? this.replyText,
      soundLevel: soundLevel ?? this.soundLevel,
      failure: failure,
      startedAt: startedAt ?? this.startedAt,
      toolNames: toolNames ?? this.toolNames,
      transcript: transcript ?? this.transcript,
    );
  }

  @override
  List<Object?> get props => [
    isCallActive,
    isMuted,
    phase,
    heardText,
    replyText,
    soundLevel,
    failure,
    startedAt,
    toolNames,
    transcript,
  ];
}
