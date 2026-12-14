/// Whether a session has a running Claude Code process, and what it is doing.
/// Declared from least to most urgent for the owner.
enum SessionLiveStatus {
  /// No running process; the transcript is still on disk.
  offline,

  /// Open and waiting for the owner's next message.
  idle,

  /// Working right now.
  busy,

  /// Blocked on a permission prompt or a question.
  waiting;

  bool isMoreUrgentThan(SessionLiveStatus other) => index > other.index;
}
