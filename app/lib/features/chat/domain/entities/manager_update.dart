import 'package:equatable/equatable.dart';

import 'voice_note.dart';

/// Something the manager said on its own: a session finished, a session needs
/// The owner, or another session wrote back.
class ManagerUpdate extends Equatable {
  final int id;
  final DateTime createdAt;
  final String text;
  final VoiceNote voiceNote;

  const ManagerUpdate({
    required this.id,
    required this.createdAt,
    required this.text,
    required this.voiceNote,
  });

  @override
  List<Object?> get props => [id, createdAt, text, voiceNote];
}
