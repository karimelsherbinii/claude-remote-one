import 'inline_markdown_parser.dart';

/// Text as a voice should read it: no markdown marks or list bullets.
abstract final class SpokenText {
  static String clean(String text) => InlineMarkdownParser.toPlainText(
    text,
  ).replaceAll(RegExp(r'^\s*[-•]\s+', multiLine: true), '').trim();
}
