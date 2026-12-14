import 'package:flutter/widgets.dart';

/// Direction of user or session content, decided by its first strong letter,
/// so an English line inside the Arabic layout keeps its punctuation and
/// ellipsis on the right side.
abstract final class ContentTextDirection {
  static final RegExp _firstStrongLetter = RegExp(
    r'[A-Za-z\u00C0-\u024F\u0590-\u08FF\uFB1D-\uFDFF\uFE70-\uFEFC]',
  );
  static final RegExp _rightToLeftLetter = RegExp(
    r'[\u0590-\u08FF\uFB1D-\uFDFF\uFE70-\uFEFC]',
  );

  /// Null when the text has no letters (numbers, symbols), so it follows the
  /// surrounding layout.
  static TextDirection? of(String text) {
    final letter = _firstStrongLetter.firstMatch(text)?.group(0);
    if (letter == null) return null;
    return _rightToLeftLetter.hasMatch(letter)
        ? TextDirection.rtl
        : TextDirection.ltr;
  }
}
