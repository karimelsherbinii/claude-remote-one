import 'package:equatable/equatable.dart';

/// The hub answered: how fast, and which voice it speaks with.
class HubStatus extends Equatable {
  final Duration responseTime;

  /// `elevenlabs:MODEL`, `azure:VOICE`, or null when the hub has no voice.
  final String? speechVoice;

  const HubStatus({required this.responseTime, required this.speechVoice});

  @override
  List<Object?> get props => [responseTime, speechVoice];
}
