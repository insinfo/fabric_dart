// Port of fabric.js `src/Intersection.fuzz.spec.ts` (fast-check → seeded
// generators, see `support/fast_check.dart`).
@TestOn('browser')
library;

import 'package:fabric_dart/src/intersection.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:test/test.dart';

import 'support/fast_check.dart';

final coordinate = fcInteger(min: -1000, max: 1000);
final point = Arbitrary<Point>(
    (r) => Point(coordinate.generate(r), coordinate.generate(r)));
final direction = point.filter((p) => p.x != 0 || p.y != 0);
const numRuns = 1000;

/// vitest `toBeCloseTo(v, 8)`.
Matcher closeTo8(num v) => closeTo(v, 0.5e-8);

void main() {
  group('Intersection property tests', () {
    test('swapping segments and reversing endpoints preserves intersections',
        () {
      fcAssert((r) {
        final a1 = point.generate(r),
            a2 = point.generate(r),
            b1 = point.generate(r),
            b2 = point.generate(r);
        final original = Intersection.intersectSegmentSegment(a1, a2, b1, b2);
        for (final [a, b, c, d] in [
          [b1, b2, a1, a2],
          [a2, a1, b1, b2],
          [a1, a2, b2, b1],
        ]) {
          final result = Intersection.intersectSegmentSegment(a, b, c, d);
          expect(result.status, original.status);
          expect(result.points, hasLength(original.points.length));
          for (var index = 0; index < result.points.length; index++) {
            final p = result.points[index];
            expect(p.x, closeTo8(original.points[index].x));
            expect(p.y, closeTo8(original.points[index].y));
          }
        }
      }, numRuns: numRuns);
    });

    test('nonparallel segments intersect at their shared endpoint', () {
      fcAssert((r) {
        final shared = point.generate(r), step = direction.generate(r);
        final normal = Point(-step.y, step.x);
        final result = Intersection.intersectSegmentSegment(
          shared.subtract(step),
          shared,
          shared,
          shared.add(normal),
        );
        expect(result.status, 'Intersection');
        expect(result.points, hasLength(1));
        expect(result.points[0].x, closeTo8(shared.x));
        expect(result.points[0].y, closeTo8(shared.y));
      }, numRuns: numRuns);
    });

    test('distinct parallel segments do not intersect', () {
      fcAssert((r) {
        final start = point.generate(r), step = direction.generate(r);
        final offset = Point(-step.y, step.x);
        final result = Intersection.intersectSegmentSegment(
          start,
          start.add(step),
          start.add(offset),
          start.add(offset).add(step),
        );
        expect(result.status, 'Parallel');
        expect(result.points, isEmpty);
      }, numRuns: numRuns);
    });

    test('overlapping collinear segments are coincident', () {
      fcAssert((r) {
        final start = point.generate(r), step = direction.generate(r);
        final result = Intersection.intersectSegmentSegment(
          start,
          start.add(step.scalarMultiply(4)),
          start.add(step),
          start.add(step.scalarMultiply(3)),
        );
        expect(result.status, 'Coincident');
      }, numRuns: numRuns);
    });

    test('contains endpoints and midpoints, including zero-length segments',
        () {
      fcAssert((r) {
        final start = point.generate(r), end = point.generate(r);
        for (final candidate in [start, end, start.midPointFrom(end)]) {
          expect(Intersection.isPointContained(candidate, start, end), true);
          expect(Intersection.isPointContained(candidate, end, start), true);
        }
        expect(Intersection.isPointContained(start, start, start), true);
        expect(
          Intersection.isPointContained(start.add(Point(1, 0)), start, start),
          false,
        );
      }, numRuns: numRuns);
    });

    test(
        'rectangle containment is independent of polygon winding and start vertex',
        () {
      final size = fcInteger(min: 1, max: 100);
      final locations = fcConstantFrom(['inside', 'outside', 'edge', 'corner']);
      fcAssert((r) {
        final start = point.generate(r),
            width = size.generate(r),
            height = size.generate(r),
            location = locations.generate(r);
        final polygon = [
          start,
          start.add(Point(width, 0)),
          start.add(Point(width, height)),
          start.add(Point(0, height)),
        ];
        final candidates = {
          'inside': start.add(Point(width / 2, height / 2)),
          'outside': start.subtract(Point(width / 2, 0)),
          'edge': start.add(Point(0, height / 2)),
          'corner': start,
        };
        for (final vertices in [
          polygon,
          polygon.reversed.toList(),
          [...polygon.sublist(1), polygon[0]],
        ]) {
          expect(
            Intersection.isPointInPolygon(candidates[location]!, vertices),
            location != 'outside',
          );
        }
      }, numRuns: numRuns);
    });
  });
}
