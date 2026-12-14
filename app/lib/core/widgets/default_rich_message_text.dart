import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../utils/content_text_direction.dart';
import '../utils/inline_markdown_parser.dart';

/// Selectable message text that shows **bold** and `code` marks as styles.
class DefaultRichMessageText extends StatelessWidget {
  final String text;
  final TextStyle? style;

  const DefaultRichMessageText({super.key, required this.text, this.style});

  @override
  Widget build(BuildContext context) {
    final baseStyle = style ?? Theme.of(context).textTheme.bodyLarge;
    return SelectableText.rich(
      textDirection: ContentTextDirection.of(text),
      TextSpan(
        style: baseStyle,
        children: [
          for (final segment in InlineMarkdownParser.parse(text))
            TextSpan(
              text: segment.text,
              style: switch (segment.style) {
                InlineTextStyle.plain => null,
                InlineTextStyle.bold => const TextStyle(
                  fontWeight: FontWeight.w600,
                ),
                InlineTextStyle.code => const TextStyle(
                  fontFamily: 'Menlo',
                  backgroundColor: AppColors.surfaceRaised,
                ),
              },
            ),
        ],
      ),
    );
  }
}
