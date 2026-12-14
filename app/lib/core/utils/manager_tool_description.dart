/// What the manager is doing or did, in the owner's words, from the tool it used.
/// Shared by the chat and the call.
abstract final class ManagerToolDescription {
  /// While the tool runs: "بيسأل GitHub عن الـ PR…".
  static String describe(String toolName) {
    return switch (toolName) {
      'mcp__hub__list_projects' => 'بيبص على كل المشاريع…',
      'mcp__hub__project_status' => 'بيقرا حالة المشروع…',
      'mcp__hub__session_tail' => 'بيقرا آخر الكلام في الـ session…',
      'mcp__hub__pr_status' => 'بيسأل GitHub عن الـ PR…',
      'mcp__hub__continue_session' => 'بيكمّل session مقفولة…',
      'mcp__hub__start_task' => 'بيفتح session جديدة…',
      'ListAgents' => 'بيشوف الـ sessions الشغالة…',
      'SendMessage' => 'بيبعت أمرك للـ session…',
      _ => 'بيدوّر…',
    };
  }

  /// After the tool finished: "سأل GitHub".
  static String describeDone(String toolName) {
    return switch (toolName) {
      'mcp__hub__list_projects' => 'بص على المشاريع',
      'mcp__hub__project_status' => 'قرا حالة المشروع',
      'mcp__hub__session_tail' => 'قرا آخر الكلام',
      'mcp__hub__pr_status' => 'سأل GitHub',
      'mcp__hub__continue_session' => 'كمّل session',
      'mcp__hub__start_task' => 'فتح session جديدة',
      'ListAgents' => 'شاف الـ sessions الشغالة',
      'SendMessage' => 'بعت للـ session',
      _ => 'دوّر',
    };
  }

  /// Tools that only load other tools; the owner never needs to see them.
  static bool isVisible(String toolName) => toolName != 'ToolSearch';

  /// One line for a finished reply: "قرا حالة المشروع ×3 · سأل GitHub".
  static String summarize(List<String> toolNames) {
    final counts = <String, int>{};
    for (final toolName in toolNames.where(isVisible)) {
      final done = describeDone(toolName);
      counts[done] = (counts[done] ?? 0) + 1;
    }
    return counts.entries
        .map(
          (entry) =>
              entry.value == 1 ? entry.key : '${entry.key} ×${entry.value}',
        )
        .join(' · ');
  }
}
