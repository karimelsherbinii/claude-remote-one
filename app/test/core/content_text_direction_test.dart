import 'package:command_center/core/utils/content_text_direction.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('English content reads left to right', () {
    expect(
      ContentTextDirection.of('What is the latest in notes-app?'),
      TextDirection.ltr,
    );
  });

  test('Arabic content reads right to left', () {
    expect(
      ContentTextDirection.of('طلبات جديدة في البورتال'),
      TextDirection.rtl,
    );
  });

  test('the first letter decides, after leading numbers and symbols', () {
    expect(ContentTextDirection.of('…12 Fix marketplace'), TextDirection.ltr);
    expect(ContentTextDirection.of('#39 تعديلات متعددة'), TextDirection.rtl);
  });

  test('text without letters follows the layout', () {
    expect(ContentTextDirection.of('12:30'), isNull);
  });
}
