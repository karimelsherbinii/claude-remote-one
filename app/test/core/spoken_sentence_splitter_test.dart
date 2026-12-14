import 'package:command_center/core/utils/spoken_sentence_splitter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('cuts finished sentences and keeps the unfinished rest', () {
    final split = SpokenSentenceSplitter.split(
      'تمام يا باشا. فيه تلات سيشنات؟ أهمهم booking',
    );
    expect(split.sentences, ['تمام يا باشا.', 'فيه تلات سيشنات؟']);
    expect(split.rest, 'أهمهم booking');
  });

  test('a stop with nothing after it waits for more text', () {
    final split = SpokenSentenceSplitter.split('PR 39.');
    expect(split.sentences, isEmpty);
    expect(split.rest, 'PR 39.');
  });

  test('a number with a point is not a sentence end', () {
    final split = SpokenSentenceSplitter.split('النسخة 2.5 نزلت. ');
    expect(split.sentences, ['النسخة 2.5 نزلت.']);
  });
}
