// Port of fabric.js `src/util/misc/radiansDegreesConversion.spec.ts`.
@TestOn('browser')
library;

import 'dart:math' as math;

import 'package:fabric_dart/src/util/misc/radians_degrees_conversion.dart';
import 'package:test/test.dart';

void main() {
  group('radiansDegreesConversion', () {
    group('degreesToRadians', () {
      test('converts degrees to radians correctly', () {
        expect(degreesToRadians(0), 0);
        expect(degreesToRadians(90), math.pi / 2);
        expect(degreesToRadians(180), math.pi);

        // PORT NOTE: TS calls it with no args (`undefined` → NaN); the Dart
        // parameter is required, so NaN is passed explicitly.
        expect(degreesToRadians(double.nan), isNaN);
      });
    });

    group('radiansToDegrees', () {
      test('converts radians to degrees correctly', () {
        expect(radiansToDegrees, isA<Function>());
        expect(radiansToDegrees(0), 0);
        expect(radiansToDegrees(math.pi / 2), 90);
        expect(radiansToDegrees(math.pi), 180);

        // PORT NOTE: see above (no-args call → NaN).
        expect(radiansToDegrees(double.nan), isNaN);
      });
    });
  });
}
