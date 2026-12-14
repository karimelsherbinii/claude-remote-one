import 'package:equatable/equatable.dart';

enum VoiceNoteStatus {
  /// The hub is still making it in the owner's voice (it takes about half a minute).
  pending,
  ready,

  /// Not made: the voice service is off or failed. The text stands alone.
  unavailable,
}

/// A manager update spoken in the owner's own voice.
class VoiceNote extends Equatable {
  final int updateId;
  final VoiceNoteStatus status;

  const VoiceNote({required this.updateId, required this.status});

  @override
  List<Object?> get props => [updateId, status];
}
