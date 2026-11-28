// Port of fabric.js `src/util/path/getBoundsOfCurve.fuzz.spec.ts`.
// fast-check is replaced by a seeded `math.Random` generator with the same
// arbitraries and properties (`numRuns: 1000`).
@TestOn('browser')
library;

import 'dart:math' as math;

import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/util/path/index.dart';
import 'package:test/test.dart';

const runs = 1000;

void main() {
  final rnd = math.Random(11);
  T pick<T>(List<T> l) => l[rnd.nextInt(l.length)];

  group('Curve bounds property tests', () {
    double coordinate() => (rnd.nextInt(2001) - 1000).toDouble();
    XY point() => Point(coordinate(), coordinate());
    List<XY> curve() {
      switch (rnd.nextInt(3)) {
        case 0:
          return [point(), point(), point(), point()];
        case 1:
          final p = point();
          return [p, p, p, p];
        default:
          final s = point(), e = point();
          return [s, s, e, e];
      }
    }

    List<XY> boundsOf(List<XY> c) => getBoundsOfCurve(
        c[0].x, c[0].y, c[1].x, c[1].y, c[2].x, c[2].y, c[3].x, c[3].y);
    XY interpolate(XY a, XY b, double t) =>
        Point((1 - t) * a.x + t * b.x, (1 - t) * a.y + t * b.y);
    XY pointOnCurve(List<XY> c, double t) {
      final ab = interpolate(c[0], c[1], t),
          bc = interpolate(c[1], c[2], t),
          cd = interpolate(c[2], c[3], t);
      return interpolate(interpolate(ab, bc, t), interpolate(bc, cd, t), t);
    }

    test(
        'contains endpoints and sampled points, including tiny and degenerate curves',
        () {
      for (var run = 0; run < runs; run++) {
        final scale = pick([1.0, 1e-6]);
        final sample = rnd.nextInt(1025);
        final scaled =
            curve().map((p) => Point(p.x * scale, p.y * scale)).toList();
        final b = boundsOf(scaled);
        final min = b[0], max = b[1];
        expect([min.x, min.y, max.x, max.y].every((v) => v.isFinite), true);
        const tolerance = 1e-9;
        for (final t in [0.0, sample / 1024, 1.0]) {
          final p = pointOnCurve(scaled, t);
          expect(p.x, greaterThanOrEqualTo(min.x - tolerance));
          expect(p.x, lessThanOrEqualTo(max.x + tolerance));
          expect(p.y, greaterThanOrEqualTo(min.y - tolerance));
          expect(p.y, lessThanOrEqualTo(max.y + tolerance));
        }
      }
    });

    test('captures extrema close to either endpoint', () {
      for (var run = 0; run < runs; run++) {
        final distance = 1 + rnd.nextInt(16);
        final nearEnd = rnd.nextBool();
        final scale = 1 + rnd.nextInt(1000);
        final y = coordinate();
        final vertex = nearEnd ? 1 - distance / 1024 : distance / 1024;
        final start = vertex * vertex;
        final end = (1 - vertex) * (1 - vertex);
        final controlPoints = [
          start,
          start - (2 * vertex) / 3,
          start - (4 * vertex) / 3 + 1 / 3,
          end,
        ].map((x) => Point(x * scale, y)).toList();
        final b = boundsOf(controlPoints);
        expect(b[0].x, closeTo(0, 5e-9));
        expect(b[1].x, closeTo(math.max(start, end) * scale, 5e-9));
        expect(b[0].y, closeTo(y, 5e-9));
        expect(b[1].y, closeTo(y, 5e-9));
      }
    });

    test('reversing a curve preserves its bounds', () {
      for (var run = 0; run < runs; run++) {
        final c = curve();
        final original = boundsOf(c);
        final reversed = boundsOf(c.reversed.toList());
        for (var i = 0; i < 2; i++) {
          expect(reversed[i].x, closeTo(original[i].x, 5e-9));
          expect(reversed[i].y, closeTo(original[i].y, 5e-9));
        }
      }
    });

    test('translating a curve translates its bounds', () {
      for (var run = 0; run < runs; run++) {
        final c = curve();
        final offset = point();
        final original = boundsOf(c);
        final translated = boundsOf(
            c.map((p) => Point(p.x + offset.x, p.y + offset.y)).toList());
        for (var i = 0; i < 2; i++) {
          expect(translated[i].x, closeTo(original[i].x + offset.x, 5e-9));
          expect(translated[i].y, closeTo(original[i].y + offset.y, 5e-9));
        }
      }
    });

    test('straight curves have the bounds of their endpoints', () {
      for (var run = 0; run < runs; run++) {
        final start = point(), step = point();
        final cps = [0, 1, 2, 3]
            .map((n) => Point(start.x + n * step.x, start.y + n * step.y))
            .toList();
        final end = cps[3];
        final b = boundsOf(cps);
        expect(b[0].x, math.min(start.x, end.x));
        expect(b[0].y, math.min(start.y, end.y));
        expect(b[1].x, math.max(start.x, end.x));
        expect(b[1].y, math.max(start.y, end.y));
      }
    });
  });
}
