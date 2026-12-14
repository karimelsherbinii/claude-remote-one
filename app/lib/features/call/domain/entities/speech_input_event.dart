import 'package:equatable/equatable.dart';

/// What the microphone heard during one listening turn.
sealed class SpeechInputEvent extends Equatable {
  const SpeechInputEvent();

  @override
  List<Object?> get props => [];
}

/// Words recognized so far; may still change.
class SpeechPartialResult extends SpeechInputEvent {
  final String text;

  const SpeechPartialResult(this.text);

  @override
  List<Object?> get props => [text];
}

/// The owner finished a sentence. Ends the listening turn.
class SpeechFinalResult extends SpeechInputEvent {
  final String text;

  const SpeechFinalResult(this.text);

  @override
  List<Object?> get props => [text];
}

/// Loudness of the voice, 0 (silent) to 1 (loud). Drives the orb.
class SpeechSoundLevel extends SpeechInputEvent {
  final double level;

  const SpeechSoundLevel(this.level);

  @override
  List<Object?> get props => [level];
}

/// The turn ended with nothing said. Ends the listening turn.
class SpeechEndedWithoutWords extends SpeechInputEvent {
  const SpeechEndedWithoutWords();
}

/// The owner spoke but the words could not be made out. Ends the listening turn.
class SpeechNotUnderstood extends SpeechInputEvent {
  const SpeechNotUnderstood();
}

/// The recognizer stopped before it really listened (no audio reached it,
/// or it never started). Ends the listening turn.
class SpeechTurnFailedToStart extends SpeechInputEvent {
  const SpeechTurnFailedToStart();
}
