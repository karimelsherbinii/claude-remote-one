import 'package:equatable/equatable.dart';

/// Where the voice note player is right now.
class VoiceNotePlayback extends Equatable {
  final bool isPlaying;
  final bool hasEnded;
  final Duration position;

  const VoiceNotePlayback({
    required this.isPlaying,
    required this.hasEnded,
    required this.position,
  });

  @override
  List<Object?> get props => [isPlaying, hasEnded, position];
}
