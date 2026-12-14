import '../../../../core/error/exceptions.dart';
import '../../domain/entities/manager_update.dart';
import '../../domain/entities/voice_note.dart';

/// Reads one item of the hub's `GET /api/updates` answer.
abstract final class ManagerUpdateModel {
  static ManagerUpdate fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final text = json['text'];
    final createdAt = DateTime.tryParse('${json['createdAt']}');
    if (id is! int || text is! String || createdAt == null) {
      throw const ParsingException('Malformed manager update');
    }
    return ManagerUpdate(
      id: id,
      createdAt: createdAt,
      text: text,
      voiceNote: VoiceNote(
        updateId: id,
        status: switch (json['voiceNote']) {
          'pending' => VoiceNoteStatus.pending,
          'ready' => VoiceNoteStatus.ready,
          _ => VoiceNoteStatus.unavailable,
        },
      ),
    );
  }
}
