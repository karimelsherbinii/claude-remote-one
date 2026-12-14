/// One Server-Sent Events message: its `event:` name and raw `data:` text.
class ServerSentEvent {
  final String name;
  final String data;

  const ServerSentEvent({required this.name, required this.data});
}
