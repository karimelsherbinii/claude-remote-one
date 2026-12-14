import 'package:command_center/core/error/exceptions.dart';
import 'package:command_center/core/network/server_sent_event.dart';
import 'package:command_center/features/chat/data/models/manager_event_model.dart';
import 'package:command_center/features/chat/domain/entities/manager_event.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  ManagerEvent? parse(String name, String data) =>
      ManagerEventModel.fromServerSentEvent(
        ServerSentEvent(name: name, data: data),
      );

  test('maps the hub events the app shows', () {
    expect(
      parse('delta', '{"type":"delta","text":"أيوه"}'),
      const ManagerTextDelta('أيوه'),
    );
    expect(
      parse('tool', '{"type":"tool","name":"mcp__hub__pr_status","input":{}}'),
      const ManagerToolActivity('mcp__hub__pr_status'),
    );
    expect(
      parse(
        'done',
        '{"type":"done","text":"اتعمل merge","sessionId":"x","error":null}',
      ),
      const ManagerReplyCompleted(text: 'اتعمل merge'),
    );
  });

  test('carries the error of a failed reply', () {
    final event =
        parse('done', '{"type":"done","text":"","error":"manager exited (1)"}')
            as ManagerReplyCompleted;
    expect(event.failed, isTrue);
    expect(event.errorMessage, 'manager exited (1)');
  });

  test('ignores intermediate text blocks', () {
    expect(parse('text', '{"type":"text","text":"progress"}'), isNull);
  });

  test('throws a parsing exception on broken JSON', () {
    expect(() => parse('delta', '{oops'), throwsA(isA<ParsingException>()));
  });
}
