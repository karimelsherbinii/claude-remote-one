import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../domain/entities/voice_note_playback.dart';
import '../../domain/repositories/voice_note_player.dart';
import '../../domain/usecases/get_voice_note_file.dart';
import 'voice_note_player_state.dart';

/// Plays manager voice notes in chat, one at a time. App-wide, so a note keeps
/// playing while the owner moves between screens.
@lazySingleton
class VoiceNotePlayerCubit extends Cubit<VoiceNotePlayerState> {
  final GetVoiceNoteFile _getVoiceNoteFile;
  final VoiceNotePlayer _player;
  StreamSubscription<VoiceNotePlayback>? _playbackSubscription;

  VoiceNotePlayerCubit(this._getVoiceNoteFile, this._player)
    : super(const VoiceNotePlayerState()) {
    _playbackSubscription = _player.playback.listen(_onPlayback);
  }

  /// Plays [updateId]'s note, or pauses / resumes it if it is the active one.
  Future<void> toggle(int updateId) async {
    if (state.activeUpdateId == updateId) {
      switch (state.phase) {
        case VoiceNotePlayerPhase.playing:
          await _player.pause();
          emit(_copy(phase: VoiceNotePlayerPhase.paused));
          return;
        case VoiceNotePlayerPhase.paused:
          await _player.play();
          emit(_copy(phase: VoiceNotePlayerPhase.playing));
          return;
        case VoiceNotePlayerPhase.loading:
          return;
        case VoiceNotePlayerPhase.idle:
          break;
      }
    }
    await _player.stop();
    emit(
      VoiceNotePlayerState(
        activeUpdateId: updateId,
        phase: VoiceNotePlayerPhase.loading,
      ),
    );
    final file = await _getVoiceNoteFile(updateId);
    if (isClosed || state.activeUpdateId != updateId) return;
    await file.fold(
      (failure) async => emit(
        VoiceNotePlayerState(failure: failure, failedUpdateId: updateId),
      ),
      (path) async {
        final duration = await _player.load(path);
        if (isClosed || state.activeUpdateId != updateId) return;
        await _player.play();
        emit(
          VoiceNotePlayerState(
            activeUpdateId: updateId,
            phase: VoiceNotePlayerPhase.playing,
            duration: duration,
          ),
        );
      },
    );
  }

  /// Stops any note, for example when a call starts.
  Future<void> stop() async {
    await _player.stop();
    emit(const VoiceNotePlayerState());
  }

  void _onPlayback(VoiceNotePlayback playback) {
    if (isClosed || state.activeUpdateId == null) return;
    if (playback.hasEnded) {
      emit(VoiceNotePlayerState(duration: state.duration));
      return;
    }
    if (state.phase == VoiceNotePlayerPhase.loading) return;
    emit(_copy(position: playback.position));
  }

  VoiceNotePlayerState _copy({
    VoiceNotePlayerPhase? phase,
    Duration? position,
  }) => VoiceNotePlayerState(
    activeUpdateId: state.activeUpdateId,
    phase: phase ?? state.phase,
    position: position ?? state.position,
    duration: state.duration,
  );

  @override
  Future<void> close() async {
    await _playbackSubscription?.cancel();
    await _player.stop();
    return super.close();
  }
}
