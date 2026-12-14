import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';

enum VoiceNotePlayerPhase { idle, loading, playing, paused }

/// The one voice note being played (or about to be), if any.
class VoiceNotePlayerState extends Equatable {
  final int? activeUpdateId;
  final VoiceNotePlayerPhase phase;
  final Duration position;
  final Duration? duration;
  final Failure? failure;

  /// The update whose voice note failed to load, so its row can say so.
  final int? failedUpdateId;

  const VoiceNotePlayerState({
    this.activeUpdateId,
    this.phase = VoiceNotePlayerPhase.idle,
    this.position = Duration.zero,
    this.duration,
    this.failure,
    this.failedUpdateId,
  });

  /// How far the active note has played, 0 to 1.
  double get progress {
    final total = duration;
    if (total == null || total == Duration.zero) return 0;
    return (position.inMilliseconds / total.inMilliseconds).clamp(0, 1);
  }

  @override
  List<Object?> get props => [
    activeUpdateId,
    phase,
    position,
    duration,
    failure,
    failedUpdateId,
  ];
}
