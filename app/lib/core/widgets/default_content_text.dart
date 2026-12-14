import 'package:flutter/material.dart';

import '../utils/content_text_direction.dart';

/// Text that comes from content (session titles, project names, messages),
/// not from the app's own copy. It reads in its own direction but stays
/// aligned to the layout's start edge, so mixed Arabic and English rows line up.
class DefaultContentText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final int? maxLines;

  const DefaultContentText(this.text, {super.key, this.style, this.maxLines});

  @override
  Widget build(BuildContext context) {
    final layoutIsRightToLeft = Directionality.of(context) == TextDirection.rtl;
    return Text(
      text,
      style: style,
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
      textDirection: ContentTextDirection.of(text),
      textAlign: layoutIsRightToLeft ? TextAlign.right : TextAlign.left,
    );
  }
}
