// Dart-only test (`svgExport.ts` has no TS spec). Moved from the former
// aggregated `test/util/misc/misc_test.dart`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/util/misc/svg_export.dart';
import 'package:test/test.dart';

void main() {
  group('svgExport (port extra)', () {
    test('matrixToSVG', () {
      expect(
          matrixToSVG([1, 0, 0, 1, 10.123456, 0]), 'matrix(1 0 0 1 10.1235 0)');
    });
  });
}
