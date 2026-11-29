// Port of fabric.js `src/util/misc/toFixed.spec.ts`.
@TestOn('browser')
library;

import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:math' as math;

import 'package:fabric_dart/src/util/internals/js_compat.dart';
import 'package:fabric_dart/src/util/misc/to_fixed.dart';
import 'package:test/test.dart';

@JS('parseFloat')
external JSNumber _nativeParseFloat(JSString value);

@JS('String')
external JSString _nativeString(JSAny? value);

/// `String(parseFloat(value.toFixed(digits)))` evaluated by the browser.
final JSFunction _toFixed = ((globalContext['Number'] as JSObject)['prototype']
    as JSObject)['toFixed'] as JSFunction;

String _nativeToFixedString(double value, int digits) {
  final fixed = _toFixed.callAsFunction(value.toJS, digits.toJS) as JSString;
  return _nativeString(_nativeParseFloat(fixed)).toDart;
}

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

  // PORT NOTE: Dart-only shortcut used by the SVG export.
  group('toFixedString (port extra)', () {
    test('matches String(parseFloat(n.toFixed(d))) of the browser', () {
      final values = <double>[
        0,
        -0.0,
        0.001,
        -0.001,
        -0.004,
        -0.005,
        0.005,
        0.015,
        1.005,
        1.5,
        -1.5,
        2.5,
        10,
        1200,
        0.1,
        0.30000000000000004,
        166.66666666666666,
        123456789.123456,
        1234567890123.456,
        12345678901234.56,
        123456789012345.67,
        1e15,
        1e16 + 2,
        9007199254740992,
        1e20,
        99999999999999999999.0,
        1e21,
        1e22,
        5e-7,
        1e-6,
        4e-7,
        0.0000015,
        double.nan,
        double.infinity,
        double.negativeInfinity,
        double.minPositive,
        double.maxFinite,
      ];
      final rnd = math.Random(99);
      for (var k = 0; k < 20000; k++) {
        final magnitude = math.pow(10, rnd.nextInt(26) - 8).toDouble();
        values.add((rnd.nextDouble() - 0.5) * magnitude);
        values.add((rnd.nextInt(2000001) - 1000000) / 1000);
      }
      for (final v in values) {
        for (var digits = 0; digits <= 9; digits++) {
          expect(
            toFixedString(v, digits),
            _nativeToFixedString(v, digits),
            reason: '$v, $digits',
          );
        }
      }
      expect(toFixedString(3, 2), '3');
    });
  });
}
