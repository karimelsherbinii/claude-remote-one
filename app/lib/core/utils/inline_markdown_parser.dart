/// How one piece of a message should look.
enum InlineTextStyle { plain, bold, code }

class InlineTextSegment {
  final String text;
  final InlineTextStyle style;

  const InlineTextSegment(this.text, this.style);
}

/// Splits the few markdown marks the manager uses (`**bold**`, `` `code` ``)
/// into styled segments. Everything else stays plain text.
abstract final class InlineMarkdownParser {
  static final RegExp _marks = RegExp(r'\*\*(.+?)\*\*|`([^`]+)`', dotAll: true);

  static List<InlineTextSegment> parse(String text) {
    final segments = <InlineTextSegment>[];
    var position = 0;
    for (final match in _marks.allMatches(text)) {
      if (match.start > position) {
        segments.add(
          InlineTextSegment(
            text.substring(position, match.start),
            InlineTextStyle.plain,
          ),
        );
      }
      final bold = match.group(1);
      segments.add(
        bold != null
            ? InlineTextSegment(bold, InlineTextStyle.bold)
            : InlineTextSegment(match.group(2)!, InlineTextStyle.code),
      );
      position = match.end;
    }
    if (position < text.length) {
      segments.add(
        InlineTextSegment(text.substring(position), InlineTextStyle.plain),
      );
    }
    return segments;
  }

  /// The text with marks removed, for reading aloud.
  static String toPlainText(String text) =>
      parse(text).map((segment) => segment.text).join();
}
