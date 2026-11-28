// Port of fabric.js `src/util/internals/cleanupSvgAttribute.test.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/util/internals/cleanup_svg_attribute.dart';
import 'package:test/test.dart';

void main() {
  group('cleanupSvgAttribute', () {
    test('add space around a single number', () {
      final cleaned = cleanupSvgAttribute('1');
      expect(cleaned, ' 1 ');
    });
    test('replace multiple spaces with a single one', () {
      final cleaned = cleanupSvgAttribute('     1    ');
      expect(cleaned, ' 1 ');
    });
    test(
        'replace commas with spaces or commas and multiple spaces with a single space',
        () {
      final cleaned = cleanupSvgAttribute('1,2 , 4');
      expect(cleaned, ' 1 2 4 ');
    });
  });
}
