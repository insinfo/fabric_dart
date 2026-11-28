// Port of fabric.js `src/util/misc/matrix.spec.ts` and `vectors.spec.ts`.
@TestOn('browser')
library;

import 'dart:math' as math;

import 'package:fabric_dart/src/constants.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/util/misc/matrix.dart';
import 'package:fabric_dart/src/util/misc/to_fixed.dart';
import 'package:fabric_dart/src/util/misc/vectors.dart';
import 'package:test/test.dart';

void main() {
  group('matrix', () {
    test('calcDimensionsMatrix', () {
      final matrix = calcDimensionsMatrix(const TComposeMatrixArgs(
        scaleX: 2,
        scaleY: 3,
        skewY: 10,
        skewX: 5,
      ));
      expect(matrix, [
        2.03085322377149, 0.5289809421253949, 0.17497732705184801, 3, 0, 0, //
      ]);
      final flipped = calcDimensionsMatrix(const TComposeMatrixArgs(
        scaleX: 2,
        scaleY: 3,
        skewY: 10,
        skewX: 5,
        flipX: true,
        flipY: true,
      ));
      expect(flipped, [
        -2.03085322377149, -0.5289809421253949, -0.17497732705184801, -3, 0,
        0, //
      ]);
    });

    test('composeMatrix', () {
      final matrix = composeMatrix(const TComposeMatrixArgs(
        scaleX: 2,
        scaleY: 3,
        skewX: 28,
        angle: 11,
        translateX: 100,
        translateY: 200,
      )).map((v) => toFixed(v, 2)).toList();
      expect(matrix, [1.96, 0.38, 0.47, 3.15, 100, 200]);
      expect(composeMatrix(const TComposeMatrixArgs()), iMatrix);
    });

    test('qrDecompose', () {
      final options = qrDecompose(iMatrix);
      expect(options.scaleX, 1);
      expect(options.scaleY, 1);
      expect(options.skewX, 0);
      expect(options.skewY, 0);
      expect(options.angle, 0);
      expect(options.translateX, 0);
      expect(options.translateY, 0);
      final o2 = qrDecompose([2, 0.4, 0.5, 3, 100, 200]);
      expect(o2.scaleX.round(), 2);
      expect(o2.scaleY.round(), 3);
      expect(o2.skewX.round(), 28);
      expect(o2.skewY, 0);
      expect(o2.angle.round(), 11);
      expect(o2.translateX, 100);
      expect(o2.translateY, 200);
      // the decomposition can be fed back to calcDimensionsMatrix
      expect(calcDimensionsMatrix(o2).length, 6);
    });

    test('calcPlaneZoom / calcPlaneScaleY', () {
      expect(calcPlaneZoom(iMatrix), 1);
      expect(calcPlaneZoom([2, 0, 0, 2, 0, 0]), 2);
      const c = math.sqrt1_2, s = math.sqrt1_2;
      expect(calcPlaneZoom([c, s, -s, c, 0, 0]), closeTo(1, 1e-9));
      expect(calcPlaneZoom([3, 0, 0, 3, 100, 200]), 3);
      expect(calcPlaneScaleY(iMatrix), 1);
      expect(calcPlaneScaleY([2, 0, 0, 3, 0, 0]), 3);
      expect(calcPlaneScaleY([3, 0, 0, 5, 100, 200]), 5);
    });

    test('transformPoint', () {
      final tp = transformPoint(Point(2, 2), [3, 0, 0, 2, 10, 4]);
      expect(tp.x.round(), 16);
      expect(tp.y.round(), 8);
    });

    test('invertTransform', () {
      expect(invertTransform([1, 2, 3, 4, 5, 6]), [-2, 1, 1.5, -0.5, 1, -2]);
    });

    test('isIdentityMatrix', () {
      expect(isIdentityMatrix([1, 0, 0, 1, 0, 0]), isTrue);
      expect(isIdentityMatrix([1, 2, 3, 4, 5, 6]), isFalse);
    });

    test('multiplyTransformMatrixArray', () {
      final m1 = <double>[1, 2, 3, 4, 10, 20];
      final m2 = <double>[5, 6, 7, 8, 30, 40];
      expect(
          multiplyTransformMatrixArray([m1, m2]), [23, 34, 31, 46, 160, 240]);
      expect(
          multiplyTransformMatrixArray([m1, m2], true), [23, 34, 31, 46, 0, 0]);
      expect(multiplyTransformMatrixArray([m1, null, m2]),
          multiplyTransformMatrices(m1, m2));
      expect(multiplyTransformMatrixArray([]), iMatrix);
    });

    test('multiplyTransformMatrices', () {
      final m = <double>[1, 1, 1, 1, 1, 1];
      expect(multiplyTransformMatrices(m, m), [2, 2, 2, 2, 3, 3]);
      expect(multiplyTransformMatrices(m, m, true), [2, 2, 2, 2, 0, 0]);
    });

    test('createRotateMatrix', () {
      expect(createRotateMatrix(const TComposeMatrixArgs(angle: 90)),
          [0, 1, -1, 0, 0, 0]);
      expect(
          createRotateMatrix(
              const TComposeMatrixArgs(angle: 90), Point(100, 200)),
          [0, 1, -1, 0, 300, 100]);
    });
  });

  group('vectors', () {
    test('isBetweenVectors right angle', () {
      final a = Point(1, 0), b = Point(0, 1);
      expect(isBetweenVectors(Point(0.5, 0.5), a, b), isTrue);
      expect(isBetweenVectors(Point(0.5, -0.5), a, b), isFalse);
      expect(isBetweenVectors(Point(-0.5, 0.5), a, b), isFalse);
      expect(isBetweenVectors(Point(-0.5, -0.5), a, b), isFalse);
      expect(isBetweenVectors(Point(1, 0.99), a, b), isTrue);
      expect(isBetweenVectors(Point(0, -0.01), a, b), isFalse);
      expect(isBetweenVectors(Point(1, 0), a, b), isTrue);
      expect(isBetweenVectors(Point(0, 1), a, b), isTrue);
    });

    test('isBetweenVectors acute angle', () {
      final a = Point(1, 0), b = Point(1, 0.5);
      expect(isBetweenVectors(Point(1, 0.25), a, b), isTrue);
      expect(isBetweenVectors(Point(-0.5, 0.5), a, b), isFalse);
      expect(isBetweenVectors(Point(-0.5, -0.5), a, b), isFalse);
      expect(isBetweenVectors(Point(0.5, -0.5), a, b), isFalse);
      expect(isBetweenVectors(Point(1, 0.2), a, b), isTrue);
      expect(isBetweenVectors(Point(1, 0.6), a, b), isFalse);
    });

    test('isBetweenVectors obtuse angle', () {
      final a = Point(1, 0.5), b = Point(1, 0);
      expect(isBetweenVectors(Point(1, 0.25), a, b), isFalse);
      expect(isBetweenVectors(Point(-0.5, 0.5), a, b), isTrue);
      expect(isBetweenVectors(Point(-0.5, -0.5), a, b), isTrue);
      expect(isBetweenVectors(Point(0.5, -0.5), a, b), isTrue);
      expect(isBetweenVectors(Point(1, -0.2), a, b), isTrue);
    });

    test('misc vector helpers', () {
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
    });
  });
}
