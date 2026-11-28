// Dart-only test (no TS spec): `lib/src/util/internals/js_compat.dart`
// reproduces JavaScript number semantics (`String(n)`, `parseFloat`,
// `parseInt`, `Math.round`, `Number#toFixed`, `%`). Cases moved from the
// former aggregated `test/util/misc/misc_test.dart`, plus JS reference values.
@TestOn('browser')
library;

import 'package:fabric_dart/src/util/internals/find_right.dart';
import 'package:fabric_dart/src/util/internals/if_na_n.dart';
import 'package:fabric_dart/src/util/internals/js_compat.dart';
import 'package:fabric_dart/src/util/internals/svg_export_check.dart';
import 'package:test/test.dart';

void main() {
  group('js_compat', () {
    test('number formatting and parsing', () {
      expect(jsNumToString(10.0), '10');
      expect(jsNumToString(-0.0), '0');
      expect(jsNumToString(0.5), '0.5');
      expect(parseFloat('10px'), 10);
      expect(parseFloat('abc').isNaN, isTrue);
      expect(jsParseInt('ff', 16), 255);
      expect(jsParseInt('12.7'), 12);
      expect(jsRound(2.5), 3);
      expect(jsRound(-2.5), -2);
      expect(jsMod(-1, 360), -1);
    });

    test('jsToFixed matches Number#toFixed', () {
      // Reference values from JS engines (V8).
      expect(jsToFixed(1.005, 2), '1.00');
      expect(jsToFixed(1.45, 1), '1.4');
      expect(jsToFixed(1.55, 1), '1.6');
      expect(jsToFixed(2.5, 0), '3');
      expect(jsToFixed(-2.5, 0), '-3');
      expect(jsToFixed(0.5, 0), '1');
      expect(jsToFixed(-0.5, 0), '-1');
      expect(jsToFixed(-0.0, 2), '0.00');
      expect(jsToFixed(-0.001, 2), '-0.00');
      expect(jsToFixed(166.66666666666666, 2), '166.67');
      expect(jsToFixed(1e21, 2), '1e+21');
      expect(jsToFixed(123.456, 0), '123');
      expect(jsToFixed(0.000001, 7), '0.0000010');
      expect(jsToFixed(double.nan, 2), 'NaN');
      expect(jsToFixed(double.infinity, 2), 'Infinity');
      expect(jsToFixed(double.negativeInfinity, 2), '-Infinity');
    });
  });

  // Other Dart-side internals without a TS spec.
  group('findRight / ifNaN / svgExportCheck (port extra)', () {
    test('findIndexRight / ifNaN', () {
      expect(findIndexRight<int>([1, 2, 3, 2], (v, _, __) => v == 2), 3);
      expect(findIndexRight<int>([1], (v, _, __) => v == 2), -1);
      expect(ifNaN(double.nan, 5), 5);
      expect(ifNaN(3, 5), 3);
    });
    test('svgExportCheck', () {
      expect(isSafeSvgStyleValue('red'), isTrue);
      expect(isSafeSvgStyleValue('url(javascript:x)'), isFalse);
      expect(isSafeSvgStyleValue('a;b'), isFalse);
      expect(getSafeSvgStyleNumber('12'), '12');
      expect(getSafeSvgStyleNumber('abc', 'x'), 'x');
    });
  });
}
