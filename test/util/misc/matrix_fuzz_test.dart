// Port of fabric.js `src/util/misc/matrix.fuzz.spec.ts` (fast-check → seeded
// generators, see `test/support/fast_check.dart`).
@TestOn('browser')
library;

import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/util/misc/matrix.dart';
import 'package:test/test.dart';

import '../../support/fast_check.dart';

final coordinate = fcInteger(min: -8000, max: 8000).map((n) => n / 8);
final point = Arbitrary<Point>(
    (r) => Point(coordinate.generate(r), coordinate.generate(r)));
// Keep scales away from zero and skew away from 90 degrees for stable inversion.
final _magnitude = fcInteger(min: 1, max: 32);
final _sign = fcConstantFrom([-1, 1]);
final scale =
    Arbitrary<double>((r) => (_sign.generate(r) * _magnitude.generate(r)) / 8);
final _angle = fcOneOf<int>([
  fcConstantFrom([-180, -90, 0, 90, 180]),
  fcInteger(min: -720, max: 720),
]);
final _skew = fcInteger(min: -60, max: 60);
final matrix = Arbitrary<List<double>>((r) => composeMatrix(TComposeMatrixArgs(
      translateX: coordinate.generate(r),
      translateY: coordinate.generate(r),
      angle: _angle.generate(r).toDouble(),
      scaleX: scale.generate(r),
      scaleY: scale.generate(r),
      skewX: _skew.generate(r).toDouble(),
      skewY: _skew.generate(r).toDouble(),
    )));
const numRuns = 1000;

/// vitest `toBeCloseTo(v, 8)`.
Matcher closeTo8(num v) => closeTo(v, 0.5e-8);

void main() {
  group('Matrix property tests', () {
    test('recovers points after applying a transform and its inverse', () {
      fcAssert((r) {
        final transform = matrix.generate(r), original = point.generate(r);
        final recovered = Point.fromXY(original)
            .transform(transform)
            .transform(invertTransform(transform));
        expect(recovered.x, closeTo8(original.x));
        expect(recovered.y, closeTo8(original.y));
      }, numRuns: numRuns);
    });

    test('preserves matrices through decomposition and recomposition', () {
      fcAssert((r) {
        final original = matrix.generate(r);
        final recomposed = composeMatrix(qrDecompose(original));
        for (var index = 0; index < recomposed.length; index++) {
          expect(recomposed[index], closeTo8(original[index]));
        }
      }, numRuns: numRuns);
    });

    test('matrix multiplication matches successive point transformations', () {
      fcAssert((r) {
        final a = matrix.generate(r),
            b = matrix.generate(r),
            original = point.generate(r);
        final combined =
            Point.fromXY(original).transform(multiplyTransformMatrices(a, b));
        final successive = Point.fromXY(original).transform(b).transform(a);
        expect(combined.x, closeTo8(successive.x));
        expect(combined.y, closeTo8(successive.y));
      }, numRuns: numRuns);
    });
  });
}
