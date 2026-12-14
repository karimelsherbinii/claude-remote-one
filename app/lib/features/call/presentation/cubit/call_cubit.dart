import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../../../../core/utils/diagnostics_log.dart';
import '../../../../core/utils/manager_tool_description.dart';
import '../../../../core/utils/spoken_sentence_splitter.dart';
import '../../../chat/domain/entities/manager_event.dart';
import '../../../chat/domain/entities/manager_message.dart';
import '../../../chat/domain/usecases/send_message_to_manager.dart';
import '../../domain/entities/call_phase.dart';
import '../../domain/entities/call_turn.dart';
import '../../domain/entities/speech_input_event.dart';
import '../../domain/usecases/listen_for_one_sentence.dart';
import '../../domain/usecases/prepare_speech.dart';
import '../../domain/usecases/speak_text.dart';
import '../../domain/usecases/stop_listening.dart';
import '../../domain/usecases/stop_speaking.dart';
import 'call_state.dart';
import 'reply_speech_queue.dart';

/// The voice call loop: listen for a sentence → ask the manager → speak the
/// answer → listen again, until the owner hangs up.
@injectable
class CallCubit extends Cubit<CallState> {
  final ListenForOneSentence _listenForOneSentence;
  final StopListening _stopListening;
  final SpeakText _speakText;
  final PrepareSpeech _prepareSpeech;
  final StopSpeaking _stopSpeaking;
  final SendMessageToManager _sendMessageToManager;

  StreamSubscription<Either<Failure, SpeechInputEvent>>? _listeningSubscription;
  StreamSubscription<Either<Failure, ManagerEvent>>? _replySubscription;

  /// Bumped on every hang-up, mute or interrupt, so callbacks from an older
  /// turn can tell they are stale and do nothing.
  int _turnNumber = 0;

  /// Turns where the recognizer never really listened are retried after a
  /// pause; several in a row mean the microphone is not working.
  static const Duration _retryDelay = Duration(milliseconds: 800);
  static const int _maximumFailedStarts = 5;
  int _failedStarts = 0;

  /// If the manager has said nothing by then, a short "one moment" is spoken,
  /// so the owner never sits in silence wondering if they were heard.
  static const Duration _silenceBeforeAcknowledgement = Duration(seconds: 4);

  CallCubit(
    this._listenForOneSentence,
    this._stopListening,
    this._speakText,
    this._prepareSpeech,
    this._stopSpeaking,
    this._sendMessageToManager,
  ) : super(const CallState());

  void startCall() {
    if (state.isCallActive) return;
    _failedStarts = 0;
    emit(CallState(isCallActive: true, startedAt: DateTime.now()));
    _listen();
  }

  /// Tapping the orb: starts the call, or cuts the answer short and listens.
  Future<void> onOrbTapped() async {
    if (!state.isCallActive) return startCall();
    if (state.phase != CallPhase.speaking) return;
    _turnNumber++;
    await _stopSpeaking(const NoParams());
    _listen();
  }

  Future<void> toggleMute() async {
    if (!state.isCallActive) return;
    if (state.isMuted) {
      emit(state.copyWith(isMuted: false));
      if (state.phase == CallPhase.idle) _listen();
      return;
    }
    emit(state.copyWith(isMuted: true));
    if (state.phase == CallPhase.listening) {
      _turnNumber++;
      await _listeningSubscription?.cancel();
      await _stopListening(const NoParams());
      emit(state.copyWith(phase: CallPhase.idle, soundLevel: 0));
    }
  }

  /// Hangs up on screen at once; the microphone and speaker are released
  /// after, so a slow audio engine never keeps the call screen up.
  Future<void> endCall() async {
    _turnNumber++;
    if (!isClosed) emit(const CallState());
    await _listeningSubscription?.cancel();
    await _replySubscription?.cancel();
    await _stopListening(const NoParams());
    await _stopSpeaking(const NoParams());
  }

  void _listen() {
    if (isClosed || !state.isCallActive || state.isMuted) return;
    final turn = ++_turnNumber;
    emit(
      state.copyWith(phase: CallPhase.listening, heardText: '', soundLevel: 0),
    );
    _listeningSubscription?.cancel();
    _listeningSubscription = _listenForOneSentence(const NoParams()).listen((
      result,
    ) {
      if (turn != _turnNumber) return;
      result.fold(_stopOnFailure, _onSpeechInput);
    });
  }

  void _onSpeechInput(SpeechInputEvent event) {
    switch (event) {
      case SpeechPartialResult(:final text):
        emit(state.copyWith(heardText: text));
      case SpeechSoundLevel(:final level):
        emit(state.copyWith(soundLevel: level));
      case SpeechFinalResult(:final text):
        _failedStarts = 0;
        _askManager(text);
      case SpeechEndedWithoutWords():
        // Real silence: keep the line open.
        _failedStarts = 0;
        _listen();
      case SpeechNotUnderstood():
        // He spoke but it was unclear: say so instead of silently listening.
        _failedStarts = 0;
        _speakThenListen(++_turnNumber, AppStrings.voiceDidNotCatch);
      case SpeechTurnFailedToStart():
        _retryAfterFailedStart();
    }
  }

  void _retryAfterFailedStart() {
    _failedStarts++;
    if (_failedStarts >= _maximumFailedStarts) {
      return _stopOnFailure(
        const SpeechUnavailableFailure(AppStrings.voiceNotHearing),
      );
    }
    final turn = _turnNumber;
    Future<void>.delayed(_retryDelay, () {
      if (turn == _turnNumber) _listen();
    });
  }

  void _askManager(String text) {
    final turn = ++_turnNumber;
    emit(
      state.copyWith(
        phase: CallPhase.thinking,
        heardText: text,
        soundLevel: 0,
        toolNames: const [],
        transcript: [
          ...state.transcript,
          CallTurn(
            speaker: CallSpeaker.owner,
            text: text,
            elapsed: _elapsedInCall(),
          ),
        ],
      ),
    );
    // Everything is spoken as soon as it can be: an acknowledgement if the
    // manager stays silent, its "let me check" line, then the answer
    // sentence by sentence while it is still being written.
    final speech = ReplySpeechQueue(
      speak: _speakText.call,
      prepare: _prepareSpeech.call,
      isStillCurrent: () => turn == _turnNumber && !isClosed,
    );
    var heardFromManager = false;
    // Text written since the last tool, and how much of it is already queued.
    var block = '';
    var queuedFromBlock = 0;
    Timer(_silenceBeforeAcknowledgement, () {
      if (turn != _turnNumber || isClosed) return;
      if (heardFromManager || speech.hasQueued) return;
      speech.say(AppStrings.voiceAcknowledgement);
    });
    _replySubscription?.cancel();
    _replySubscription =
        _sendMessageToManager(
          ManagerMessage(text: text, channel: ConversationChannel.voice),
        ).listen((result) {
          if (turn != _turnNumber) return;
          result.fold(
            (failure) =>
                _speakThenListen(turn, failure.message, failure: failure),
            (event) {
              switch (event) {
                case ManagerToolActivity(:final toolName):
                  heardFromManager = true;
                  // Finish saying what the manager wrote before the tool,
                  // or say a generic line if it wrote nothing.
                  final unsaid = block.substring(queuedFromBlock);
                  if (unsaid.trim().isNotEmpty) {
                    speech.say(unsaid);
                  } else if (!speech.hasQueued) {
                    speech.say(AppStrings.voiceFiller);
                  }
                  block = '';
                  queuedFromBlock = 0;
                  emit(
                    state.copyWith(
                      phase: CallPhase.thinking,
                      toolNames: ManagerToolDescription.isVisible(toolName)
                          ? [...state.toolNames, toolName]
                          : state.toolNames,
                    ),
                  );
                case ManagerTextDelta(:final text):
                  heardFromManager = true;
                  block += text;
                  final split = SpokenSentenceSplitter.split(
                    block.substring(queuedFromBlock),
                  );
                  if (split.sentences.isEmpty) break;
                  for (final sentence in split.sentences) {
                    speech.say(sentence);
                  }
                  queuedFromBlock = block.length - split.rest.length;
                  emit(
                    state.copyWith(
                      phase: CallPhase.speaking,
                      replyText: block.substring(0, queuedFromBlock).trim(),
                    ),
                  );
                case ManagerReplyCompleted(:final text, :final errorMessage):
                  final answer =
                      errorMessage ?? (text.isNotEmpty ? text : block);
                  // The answer is the last block: say only what is not
                  // queued yet. If it differs from what streamed, say it all.
                  final queued = block.substring(0, queuedFromBlock).trim();
                  final unsaid =
                      errorMessage == null &&
                          queued.isNotEmpty &&
                          answer.trim().startsWith(queued)
                      ? answer.trim().substring(queued.length)
                      : answer;
                  emit(
                    state.copyWith(
                      transcript: [
                        ...state.transcript,
                        CallTurn(
                          speaker: CallSpeaker.manager,
                          text: answer,
                          elapsed: _elapsedInCall(),
                          toolNames: state.toolNames,
                        ),
                      ],
                    ),
                  );
                  speech.done.whenComplete(
                    () => _speakThenListen(turn, unsaid, caption: answer),
                  );
              }
            },
          );
        });
  }

  Duration _elapsedInCall() {
    final startedAt = state.startedAt;
    return startedAt == null
        ? Duration.zero
        : DateTime.now().difference(startedAt);
  }

  /// Says [text] (nothing if it is empty), then listens again. [caption] is
  /// what the screen shows, when more was said before [text].
  Future<void> _speakThenListen(
    int turn,
    String text, {
    String? caption,
    Failure? failure,
  }) async {
    if (turn != _turnNumber || isClosed) return;
    emit(
      state.copyWith(
        phase: CallPhase.speaking,
        replyText: caption ?? text,
        failure: failure,
      ),
    );
    if (text.trim().isNotEmpty) {
      final spoken = await _speakText(text);
      spoken.fold(
        (failure) =>
            DiagnosticsLog.write('call', 'speak failed: ${failure.message}'),
        (_) {},
      );
    }
    if (turn != _turnNumber || isClosed) return;
    _listen();
  }

  void _stopOnFailure(Failure failure) {
    // Permission or engine problems will not fix themselves; stop the loop.
    emit(
      state.copyWith(
        phase: CallPhase.idle,
        isCallActive: false,
        soundLevel: 0,
        failure: failure,
      ),
    );
  }

  @override
  void onChange(Change<CallState> change) {
    super.onChange(change);
    final next = change.nextState;
    if (change.currentState.phase != next.phase || next.failure != null) {
      DiagnosticsLog.write(
        'call',
        'phase=${next.phase.name} active=${next.isCallActive} failure=${next.failure?.message}',
      );
    }
  }

  @override
  Future<void> close() async {
    await endCall();
    return super.close();
  }
}
