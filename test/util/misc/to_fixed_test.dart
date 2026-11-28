// Port of fabric.js `src/util/misc/toFixed.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/util/internals/js_compat.dart';
import 'package:fabric_dart/src/util/misc/to_fixed.dart';
import 'package:test/test.dart';

void main() {
  group('toFixed', () {
    test('correctly formats numbers with specified decimal precision', () {
      void testValue(Object what) {
        expect(toFixed(what, 2), 166.67);
        expect(toFixed(what, 5), 166.66667);
        expect(toFixed(what, 0), 167);

        final Object fractionless = what is num
            ? jsParseInt(jsNumberToString(what))
            : (what as String).substring(0, what.indexOf('.'));

        expect(toFixed(fractionless, 2), 166);
      }

      // Test with string input
      testValue('166.66666666666666666666');

      // Test with number input
      testValue(166.66666666666666666666);
    });
  });
}
