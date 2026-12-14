/// Lines spoken while the manager is still answering, in order: each line's
/// audio starts being made as soon as it is queued, and lines queued after
/// The owner interrupted (or hung up) are dropped.
class ReplySpeechQueue {
  final Future<Object?> Function(String text) speak;
  final void Function(String text) prepare;
  final bool Function() isStillCurrent;
  Future<void> _spoken = Future<void>.value();
  bool _hasQueued = false;

  ReplySpeechQueue({
    required this.speak,
    required this.prepare,
    required this.isStillCurrent,
  });

  /// Whether anything was queued yet (an acknowledgement, a sentence...).
  bool get hasQueued => _hasQueued;

  /// Completes once every queued line has been said.
  Future<void> get done => _spoken;

  void say(String text) {
    final line = text.trim();
    if (line.isEmpty) return;
    _hasQueued = true;
    prepare(line);
    _spoken = _spoken.then((_) async {
      if (isStillCurrent()) await speak(line);
    });
  }
}
