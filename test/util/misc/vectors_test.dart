// Port of fabric.js `src/util/misc/vectors.spec.ts`.
@TestOn('browser')
library;

import 'dart:math' as math;

import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/util/misc/vectors.dart';
import 'package:test/test.dart';

void main() {
  group('vectors', () {
    group('rotateVector', () {
      test('exists as a function', () {
        expect(rotateVector, isA<Function>());
      });
    });

    group('isBetweenVectors', () {
      test('exists as a function', () {
        expect(isBetweenVectors, isA<Function>(),
            reason: 'isBetweenVectors is a function');
      });

      group('right angle tests', () {
        final initialVector = Point(1, 0);
        final finalVector = Point(0, 1);

        test('correctly identifies vectors between two perpendicular vectors',
            () {
          expect(isBetweenVectors(Point(0.5, 0.5), initialVector, finalVector),
              true,
              reason: 'isBetweenVectors right angle #1');
          expect(isBetweenVectors(Point(0.5, -0.5), initialVector, finalVector),
              false,
              reason: 'isBetweenVectors right angle #2');
          expect(isBetweenVectors(Point(-0.5, 0.5), initialVector, finalVector),
              false,
              reason: 'isBetweenVectors right angle #3');
          expect(
              isBetweenVectors(Point(-0.5, -0.5), initialVector, finalVector),
              false,
              reason: 'isBetweenVectors right angle #4');
          expect(isBetweenVectors(Point(1, 0.99), initialVector, finalVector),
              true,
              reason: 'isBetweenVectors right angle #5');
          expect(isBetweenVectors(Point(0, -0.01), initialVector, finalVector),
              false,
              reason: 'isBetweenVectors right angle #6');
          expect(
              isBetweenVectors(Point(1, 0), initialVector, finalVector), true,
              reason: 'isBetweenVectors right angle #7');
          expect(
              isBetweenVectors(Point(0, 1), initialVector, finalVector), true,
              reason: 'isBetweenVectors right angle #8');
        });
      });

      group('acute angle tests', () {
        final initialVector = Point(1, 0);
        final finalVector = Point(1, 0.5);

        test(
            'correctly identifies vectors between two vectors forming an acute angle',
            () {
          expect(isBetweenVectors(Point(1, 0.25), initialVector, finalVector),
              true,
              reason: 'isBetweenVectors acute angle #1');
          expect(isBetweenVectors(Point(-0.5, 0.5), initialVector, finalVector),
              false,
              reason: 'isBetweenVectors acute angle #2');
          expect(
              isBetweenVectors(Point(-0.5, -0.5), initialVector, finalVector),
              false,
              reason: 'isBetweenVectors acute angle #3');
          expect(isBetweenVectors(Point(0.5, -0.5), initialVector, finalVector),
              false,
              reason: 'isBetweenVectors acute angle #4');
          expect(
              isBetweenVectors(Point(1, 0.2), initialVector, finalVector), true,
              reason: 'isBetweenVectors acute angle #5');
          expect(isBetweenVectors(Point(1, 0.6), initialVector, finalVector),
              false,
              reason: 'isBetweenVectors acute angle #6');
        });
      });

      group('obtuse angle tests', () {
        final initialVector = Point(1, 0.5);
        final finalVector = Point(1, 0);

        test(
            'correctly identifies vectors between two vectors forming an obtuse angle',
            () {
          expect(isBetweenVectors(Point(1, 0.25), initialVector, finalVector),
              false,
              reason: 'isBetweenVectors obtuse angle #1');
          expect(isBetweenVectors(Point(-0.5, 0.5), initialVector, finalVector),
              true,
              reason: 'isBetweenVectors obtuse angle #2');
          expect(
              isBetweenVectors(Point(-0.5, -0.5), initialVector, finalVector),
              true,
              reason: 'isBetweenVectors obtuse angle #3');
          expect(isBetweenVectors(Point(0.5, -0.5), initialVector, finalVector),
              true,
              reason: 'isBetweenVectors obtuse angle #4');
          expect(isBetweenVectors(Point(1, -0.2), initialVector, finalVector),
              true,
              reason: 'isBetweenVectors obtuse angle #5');
        });
      });
    });

    // Extra (port phase) cases kept from the former `matrix_test.dart`.
    test('misc vector helpers (port extra)', () {
      expect(magnitude(Point(3, 4)), 5);
      final u = getUnitVector(Point(3, 4));
      expect(u.x, closeTo(0.6, 1e-12));
      expect(u.y, closeTo(0.8, 1e-12));
      expect(crossProduct(Point(1, 0), Point(0, 1)), 1);
      expect(dotProduct(Point(1, 2), Point(3, 4)), 11);
      expect(calcVectorRotation(Point(0, 1)), closeTo(math.pi / 2, 1e-12));
      final o = getOrthonormalVector(Point(2, 0));
      expect(o.x, closeTo(0, 1e-12));
      expect(o.y, 1);
      final v = createVector(Point(1, 1), Point(4, 5));
      expect(v.x, 3);
      expect(v.y, 4);
      final r = rotateVector(Point(1, 0), math.pi / 2);
      expect(r.x, 0);
      expect(r.y, 1);
    });
  });
}
