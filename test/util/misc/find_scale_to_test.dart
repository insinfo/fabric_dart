// Port of fabric.js `src/util/misc/findScaleTo.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/typedefs.dart';
import 'package:fabric_dart/src/util/misc/find_scale_to.dart';
import 'package:test/test.dart';

void main() {
  group('findScaleTo', () {
    group('findScaleToFit', () {
      test('calculates correct scale factors to fit dimensions', () {
        final scale1 = findScaleToFit(
          TSize(width: 100, height: 200),
          TSize(width: 50, height: 50),
        );

        expect(scale1, 0.25, reason: 'findScaleToFit is 0.25');

        final scale2 = findScaleToFit(
          TSize(width: 10, height: 25),
          TSize(width: 50, height: 50),
        );

        expect(scale2, 2, reason: 'findScaleToFit is 2');
      });
    });

    group('findScaleToCover', () {
      test('calculates correct scale factors to cover dimensions', () {
        final scale1 = findScaleToCover(
          TSize(width: 100, height: 200),
          TSize(width: 50, height: 50),
        );

        expect(scale1, 0.5, reason: 'scaleToCover is 0.5');

        final scale2 = findScaleToCover(
          TSize(width: 10, height: 25),
          TSize(width: 50, height: 50),
        );

        expect(scale2, 5, reason: 'scaleToCover is 5');
      });
    });
  });
}
