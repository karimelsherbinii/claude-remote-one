import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../../../../core/network/hub_api_client.dart';
import '../../../../core/utils/diagnostics_log.dart';

/// One sentence streamed to the hub while the owner speaks, recognized live
/// (hub: WebSocket /api/transcribe/stream). Audio sent before the socket is
/// open is held and sent once it opens.
class LiveTranscriptionConnection {
  /// How long to wait for the final text once the sentence ended.
  static const Duration _finalTimeout = Duration(seconds: 5);

  final void Function(String partialText) _onPartial;
  final List<Uint8List> _waitingAudio = [];
  final Completer<String?> _finalText = Completer<String?>();
  WebSocket? _socket;
  bool _failed = false;
  bool _ended = false;

  LiveTranscriptionConnection._(this._onPartial);

  /// Starts connecting at once; audio can be sent right away.
  static LiveTranscriptionConnection open(
    HubApiClient hubApiClient, {
    required void Function(String partialText) onPartial,
  }) {
    final connection = LiveTranscriptionConnection._(onPartial);
    connection._connect(hubApiClient);
    return connection;
  }

  Future<void> _connect(HubApiClient hubApiClient) async {
    try {
      final socket = await hubApiClient.openWebSocket('/api/transcribe/stream');
      _socket = socket;
      socket.listen(
        _onMessage,
        onDone: () => _complete(null),
        onError: (Object error) => _fail('socket error: $error'),
      );
      for (final chunk in _waitingAudio) {
        socket.add(chunk);
      }
      _waitingAudio.clear();
      if (_ended) socket.add(jsonEncode({'type': 'end'}));
    } catch (error) {
      _fail('could not connect: $error');
    }
  }

  void sendAudio(Uint8List chunk) {
    if (_failed || _ended) return;
    final socket = _socket;
    if (socket == null) {
      _waitingAudio.add(chunk);
    } else {
      socket.add(chunk);
    }
  }

  /// The owner stopped speaking: returns the recognized text, or null if the
  /// live path failed (the caller then transcribes the recording instead).
  Future<String?> finish() {
    if (!_ended) {
      _ended = true;
      _socket?.add(jsonEncode({'type': 'end'}));
    }
    return _finalText.future.timeout(
      _finalTimeout,
      onTimeout: () {
        DiagnosticsLog.write('speech-in', 'live final timed out');
        close();
        return null;
      },
    );
  }

  void close() {
    _ended = true;
    _socket?.close();
    _complete(null);
  }

  void _onMessage(Object? data) {
    if (data is! String) return;
    final Map<String, dynamic> message;
    try {
      message = jsonDecode(data) as Map<String, dynamic>;
    } on FormatException {
      return;
    }
    final text = (message['text'] as String? ?? '').trim();
    switch (message['type']) {
      case 'partial':
        if (text.isNotEmpty) _onPartial(text);
      case 'final':
        _complete(text);
      case 'error':
        _fail('${message['message']}');
    }
  }

  void _fail(String reason) {
    DiagnosticsLog.write('speech-in', 'live recognition failed: $reason');
    _failed = true;
    _waitingAudio.clear();
    _complete(null);
  }

  void _complete(String? text) {
    if (!_finalText.isCompleted) _finalText.complete(text);
  }
}
