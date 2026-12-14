/// Cuts streaming reply text into whole sentences, so a call can start
/// speaking the first one while the rest is still being written.
abstract final class SpokenSentenceSplitter {
  /// A sentence ends at . ! ? ؟ … or a line break, followed by whitespace.
  static final RegExp _sentenceEnd = RegExp(r'[.!?؟…]+\s+|\n+');

  /// The complete sentences at the start of [text], and the unfinished rest.
  static ({List<String> sentences, String rest}) split(String text) {
    final sentences = <String>[];
    var start = 0;
    for (final match in _sentenceEnd.allMatches(text)) {
      final sentence = text.substring(start, match.end).trim();
      if (sentence.isNotEmpty) sentences.add(sentence);
      start = match.end;
    }
    return (sentences: sentences, rest: text.substring(start));
  }
}
