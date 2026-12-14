/// What the voice call is doing right now. Drives the orb and the status line.
enum CallPhase {
  /// No voice session (the voice pipeline is not built yet, or the call ended).
  idle,

  /// Microphone open, the owner is talking.
  listening,

  /// Manager is working on the answer.
  thinking,

  /// Manager's answer is being spoken.
  speaking,
}
