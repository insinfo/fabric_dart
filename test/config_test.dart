// Dart-only test (`config.ts` has no TS spec). Moved from the former
// aggregated `test/util/misc/misc_test.dart`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/config.dart';
import 'package:fabric_dart/src/env/index.dart';
import 'package:test/test.dart';

void main() {
  group('config (port extra)', () {
    tearDown(config.restoreDefaults);

    test('configure / fonts / restoreDefaults', () {
      config.configure({'NUM_FRACTION_DIGITS': 2, 'devicePixelRatio': 3});
      expect(config.NUM_FRACTION_DIGITS, 2);
      expect(getDevicePixelRatio(), 3);
      config.addFonts({'a': 'a.ttf', 'b': 'b.ttf'});
      config.removeFonts(['a']);
      expect(config.fontPaths, {'b': 'b.ttf'});
      config.clearFonts();
      expect(config.fontPaths, isEmpty);
      config.restoreDefaults();
      expect(config.NUM_FRACTION_DIGITS, 4);
      expect(config.devicePixelRatio, isNull);
      expect(getDevicePixelRatio(), greaterThanOrEqualTo(1));
    });
  });
}
