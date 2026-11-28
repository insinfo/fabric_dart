// Port of fabric.js `src/parser/constants.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/parser/constants.dart';
import 'package:test/test.dart';

void main() {
  group('reViewBoxAttrValue', () {
    test('can detect valid viewbox', () {
      expect(reViewBoxAttrValue.hasMatch('0 0 408 1'), true);
      final parsed = reViewBoxAttrValue.firstMatch('0 0 408 1')!;
      expect(parsed.group(1), '0');
      expect(parsed.group(2), '0');
      expect(parsed.group(3), '408');
      expect(parsed.group(4), '1');
    });
    test('can detect valid viewbox', () {
      expect(reViewBoxAttrValue.hasMatch('0.2 -0.0 -408.3 1'), true);
      final parsed = reViewBoxAttrValue.firstMatch('0.2 -0.0 -408.3 1')!;
      expect(parsed.group(1), '0.2');
      expect(parsed.group(2), '-0.0');
      expect(parsed.group(3), '-408.3');
      expect(parsed.group(4), '1');
    });
    test('can detect invalid viewbox missing one number', () {
      expect(reViewBoxAttrValue.hasMatch('0 0 408'), false);
    });
    test('can detect invalid viewbox with extra numbers', () {
      expect(reViewBoxAttrValue.hasMatch('0 0 408 1 1'), false);
    });
    test('viewbox with mixed separator', () {
      expect(reViewBoxAttrValue.hasMatch('0,0 100,50'), true);
      final parsed = reViewBoxAttrValue.firstMatch('0,0 100,50')!;
      expect(parsed.group(1), '0');
      expect(parsed.group(2), '0');
      expect(parsed.group(3), '100');
      expect(parsed.group(4), '50');
    });
  });
}
