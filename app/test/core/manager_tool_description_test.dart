import 'package:command_center/core/utils/call_duration_formatter.dart';
import 'package:command_center/core/utils/manager_tool_description.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('summarizes finished tools once each, counting repeats', () {
    final summary = ManagerToolDescription.summarize([
      'ToolSearch',
      'mcp__hub__project_status',
      'mcp__hub__project_status',
      'mcp__hub__pr_status',
    ]);

    expect(summary, 'قرا حالة المشروع ×2 · سأل GitHub');
  });

  test('summary is empty when the manager used no visible tool', () {
    expect(ManagerToolDescription.summarize(['ToolSearch']), isEmpty);
  });

  test('formats call duration as minutes and seconds', () {
    expect(CallDurationFormatter.format(const Duration(seconds: 47)), '00:47');
    expect(
      CallDurationFormatter.format(const Duration(hours: 1, seconds: 5)),
      '1:00:05',
    );
  });
}
