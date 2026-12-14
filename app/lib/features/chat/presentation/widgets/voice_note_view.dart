import 'package:flutter/material.dart';

import '../../domain/entities/voice_note.dart';
import 'voice_note_pending_label.dart';
import 'voice_note_player_bar.dart';

/// Under a manager update: its voice note, still being made, or nothing.
class VoiceNoteView extends StatelessWidget {
  final VoiceNote voiceNote;

  const VoiceNoteView({super.key, required this.voiceNote});

  @override
  Widget build(BuildContext context) {
    return switch (voiceNote.status) {
      VoiceNoteStatus.pending => const VoiceNotePendingLabel(),
      VoiceNoteStatus.ready => VoiceNotePlayerBar(
        updateId: voiceNote.updateId,
      ),
      VoiceNoteStatus.unavailable => const SizedBox.shrink(),
    };
  }
}
