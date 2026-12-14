import 'package:command_center/core/utils/inline_markdown_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('splits bold and code marks', () {
    final segments = InlineMarkdownParser.parse(
      '- **مفيش PR مفتوح** في `storefront` دلوقتي',
    );
    expect(segments.map((segment) => segment.style), [
      InlineTextStyle.plain,
      InlineTextStyle.bold,
      InlineTextStyle.plain,
      InlineTextStyle.code,
      InlineTextStyle.plain,
    ]);
    expect(segments[1].text, 'مفيش PR مفتوح');
  });

  test('plain text for reading aloud has no marks', () {
    expect(
      InlineMarkdownParser.toPlainText('**أيوه** اتعمل `merge`'),
      'أيوه اتعمل merge',
    );
  });
}
