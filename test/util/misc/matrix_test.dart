// Port of fabric.js `src/util/misc/matrix.spec.ts`.
@TestOn('browser')
library;

import 'dart:math' as math;

import 'package:fabric_dart/src/constants.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/typedefs.dart';
import 'package:fabric_dart/src/util/internals/js_compat.dart';
import 'package:fabric_dart/src/util/misc/matrix.dart';
import 'package:fabric_dart/src/util/misc/to_fixed.dart';
import 'package:test/test.dart';

import '../../support/matchers.dart' show equalsPoint;

/// vitest `toBeCloseTo(v)` (default precision 2).
Matcher closeTo2(num v) => closeTo(v, 0.005);

void main() {
  group('matrix', () {
    group('calcDimensionsMatrix', () {
      test('calculates dimension matrices correctly', () {
        final matrix = calcDimensionsMatrix(const TComposeMatrixArgs(
          scaleX: 2,
          scaleY: 3,
          skewY: 10,
          skewX: 5,
        ));

        final expected = [
          2.03085322377149, 0.5289809421253949, 0.17497732705184801, 3, 0, 0, //
        ];

        expect(matrix, expected, reason: 'dimensions matrix is equal');

        final matrixFlipped = calcDimensionsMatrix(const TComposeMatrixArgs(
          scaleX: 2,
          scaleY: 3,
          skewY: 10,
          skewX: 5,
          flipX: true,
          flipY: true,
        ));

        final expectedFlipped = [
          -2.03085322377149, -0.5289809421253949, -0.17497732705184801, -3, 0,
          0, //
        ];

        expect(matrixFlipped, expectedFlipped,
            reason: 'dimensions matrix flipped is equal');
      });
    });

    group('composeMatrix', () {
      test('composes matrix with transformation values correctly', () {
        final matrix = composeMatrix(const TComposeMatrixArgs(
          scaleX: 2,
          scaleY: 3,
          skewX: 28,
          angle: 11,
          translateX: 100,
          translateY: 200,
        )).map((val) => toFixed(val, 2)).toList();

        expect(matrix, [1.96, 0.38, 0.47, 3.15, 100, 200],
            reason: 'matrix is composed correctly');
      });

      test('returns identity matrix with empty options', () {
        final matrix = composeMatrix(const TComposeMatrixArgs());

        expect(matrix, iMatrix, reason: 'default is identity matrix');
      });
    });

    group('qrDecompose', () {
      test('correctly decomposes identity matrix', () {
        final options = qrDecompose(iMatrix);

        expect(options.scaleX, 1, reason: 'imatrix has scale 1');
        expect(options.scaleY, 1, reason: 'imatrix has scale 1');
        expect(options.skewX, 0, reason: 'imatrix has skewX 0');
        expect(options.skewY, 0, reason: 'imatrix has skewY 0');
        expect(options.angle, 0, reason: 'imatrix has angle 0');
        expect(options.translateX, 0, reason: 'imatrix has translateX 0');
        expect(options.translateY, 0, reason: 'imatrix has translateY 0');
      });

      test('correctly decomposes transformation matrix', () {
        final options = qrDecompose([2, 0.4, 0.5, 3, 100, 200]);

        expect(jsRound(options.scaleX), 2,
            reason: 'matrix has expected scaleX');
        expect(jsRound(options.scaleY), 3,
            reason: 'matrix has expected scaleY');
        expect(jsRound(options.skewX), 28, reason: 'matrix has expected skewX');
        expect(options.skewY, 0, reason: 'matrix has skewY 0');
        expect(jsRound(options.angle), 11, reason: 'matrix has expected angle');
        expect(options.translateX, 100, reason: 'matrix has translateX 100');
        expect(options.translateY, 200, reason: 'matrix has translateY 200');
      });
    });

    group('calcPlaneZoom', () {
      test('returns 1 for the identity matrix', () {
        expect(calcPlaneZoom(iMatrix), 1);
      });

      test('returns the scale factor of a pure scale matrix', () {
        expect(calcPlaneZoom([2, 0, 0, 2, 0, 0]), 2);
      });

      test('returns the scale factor of a rotated matrix regardless of angle',
          () {
        const cos = math.sqrt1_2, sin = math.sqrt1_2;
        expect(calcPlaneZoom([cos, sin, -sin, cos, 0, 0]), closeTo2(1));
        expect(calcPlaneZoom([2 * cos, 2 * sin, -2 * sin, 2 * cos, 0, 0]),
            closeTo2(2));
      });

      test('is independent of translation', () {
        expect(calcPlaneZoom([3, 0, 0, 3, 100, 200]), 3);
      });
    });

    group('calcPlaneScaleY', () {
      test('returns 1 for the identity matrix', () {
        expect(calcPlaneScaleY(iMatrix), 1);
      });

      test('returns the scale factor of a pure uniform scale matrix', () {
        expect(calcPlaneScaleY([2, 0, 0, 2, 0, 0]), 2);
      });

      test('returns the Y scale factor of a rotated matrix regardless of angle',
          () {
        const cos = math.sqrt1_2, sin = math.sqrt1_2;
        expect(calcPlaneScaleY([cos, sin, -sin, cos, 0, 0]), closeTo2(1));
        expect(calcPlaneScaleY([2 * cos, 2 * sin, -2 * sin, 2 * cos, 0, 0]),
            closeTo2(2));
      });

      test(
          'returns the Y-axis scale independently for a non-uniform scale matrix',
          () {
        expect(calcPlaneScaleY([2, 0, 0, 3, 0, 0]), 3);
      });

      test('is independent of translation', () {
        expect(calcPlaneScaleY([3, 0, 0, 5, 100, 200]), 5);
      });
    });

    group('transformPoint', () {
      test('transforms a point using a transformation matrix', () {
        final point = Point(2, 2);
        final TMat2D matrix = [3, 0, 0, 2, 10, 4];
        final tp = transformPoint(point, matrix);

        expect(jsRound(tp.x), 16);
        expect(jsRound(tp.y), 8);
      });
    });

    group('invertTransform', () {
      test('correctly inverts transform', () {
        expect(invertTransform, isA<Function>());
        final TMat2D m1 = [1, 2, 3, 4, 5, 6];
        final m3 = invertTransform(m1);
        expect(m3, [-2, 1, 1.5, -0.5, 1, -2]);
      });
    });

    group('identityMatrix', () {
      test('correctly checks identity matrix', () {
        // Test identity matrix
        expect(isIdentityMatrix([1, 0, 0, 1, 0, 0]), true);
        // Test non-identity matrix
        expect(isIdentityMatrix([1, 2, 3, 4, 5, 6]), false);
      });
    });

    group('multiplyTransformMatrixArray', () {
      test('multiplies arrays of transform matrices correctly', () {
        final TMat2D m1 = [1, 2, 3, 4, 10, 20];
        final TMat2D m2 = [5, 6, 7, 8, 30, 40];

        expect(
            multiplyTransformMatrixArray([m1, m2]), [23, 34, 31, 46, 160, 240]);

        expect(multiplyTransformMatrixArray([m1, m2], true),
            [23, 34, 31, 46, 0, 0]);

        expect(multiplyTransformMatrixArray([m1, m2]),
            multiplyTransformMatrices(m1, m2));

        expect(multiplyTransformMatrixArray([m1, m2], true),
            multiplyTransformMatrices(m1, m2, true));
      });
    });

    group('multiplyTransformMatrices', () {
      test('multiplies transformation matrices correctly', () {
        final TMat2D m1 = [1, 1, 1, 1, 1, 1];
        final TMat2D m2 = [1, 1, 1, 1, 1, 1];

        final m3 = multiplyTransformMatrices(m1, m2);
        expect(m3, [2, 2, 2, 2, 3, 3]);

        final m3WithZeroTranslation = multiplyTransformMatrices(m1, m2, true);
        expect(m3WithZeroTranslation, [2, 2, 2, 2, 0, 0]);
      });
    });

    group('createRotateMatrix', () {
      test('creates correct rotation matrix for basic angle', () {
        final matrix = createRotateMatrix(const TComposeMatrixArgs(angle: 90));
        final expected = [0, 1, -1, 0, 0, 0];

        expect(matrix, expected);
      });

      test('creates correct rotation matrix with origin point', () {
        final matrix = createRotateMatrix(
            const TComposeMatrixArgs(angle: 90), Point(100, 200));
        final expected = [0, 1, -1, 0, 300, 100];

        expect(matrix, expected);
        expect(Point().rotate(math.pi / 2, Point(100, 200)),
            equalsPoint(300, 100));
      });
    });

    // Extra (port phase) cases kept from the previous partial port.
    test('qrDecompose output feeds calcDimensionsMatrix (port extra)', () {
      final o2 = qrDecompose([2, 0.4, 0.5, 3, 100, 200]);
      expect(calcDimensionsMatrix(o2).length, 6);
      expect(multiplyTransformMatrixArray([]), iMatrix);
      final TMat2D m1 = [1, 2, 3, 4, 10, 20];
      final TMat2D m2 = [5, 6, 7, 8, 30, 40];
      expect(multiplyTransformMatrixArray([m1, null, m2]),
          multiplyTransformMatrices(m1, m2));
    });
  });
}
