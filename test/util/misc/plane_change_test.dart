// Port of fabric.js `src/util/misc/planeChange.spec.ts`.
@TestOn('browser')
library;

import 'dart:math' as math;

import 'package:fabric_dart/src/constants.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/shapes/group.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:fabric_dart/src/typedefs.dart';
import 'package:fabric_dart/src/util/misc/matrix.dart';
import 'package:fabric_dart/src/util/misc/object_transforms.dart';
import 'package:fabric_dart/src/util/misc/plane_change.dart';
import 'package:test/test.dart';

import '../../support/matchers.dart';

/// TS `vi.spyOn(group, 'isOnACache').mockReturnValue(false)`.
class _NoCacheGroup extends Group {
  _NoCacheGroup() : super();
  @override
  bool isOnACache() => false;
}

void main() {
  group('Plane Change', () {
    test('calcPlaneChangeMatrix', () {
      final TMat2D m1 = [1, 2, 3, 4, 5, 6];
      final TMat2D s = [2, 0, 0, 0.5, 0, 0];
      expect(calcPlaneChangeMatrix(), iMatrix);
      expect(calcPlaneChangeMatrix(null, m1), invertTransform(m1));
      expect(calcPlaneChangeMatrix(iMatrix, m1), invertTransform(m1));
      expect(calcPlaneChangeMatrix(m1, null), m1);
      expect(calcPlaneChangeMatrix(m1, iMatrix), m1);
      expect(calcPlaneChangeMatrix(m1, m1), iMatrix);
      expect(calcPlaneChangeMatrix(m1, s),
          multiplyTransformMatrices(invertTransform(s), m1));
    });

    test('sendPointToPlane', () {
      final TMat2D s = [2, 0, 0, 0.5, 50, 50];
      final point = Point(1, 1);
      expect(sendPointToPlane(point, s), equalsPoint(52, 50.5));
      expect(sendPointToPlane(point, null, s), equalsPoint(-24.5, -98));
      expect(
          sendPointToPlane(point,
              createRotateMatrix(const TComposeMatrixArgs(angle: 90)), s),
          equalsPoint(-25.5, -98));
      expect(sendPointToPlane(point, s, s), equalsPoint(point.x, point.y));
      expect(sendPointToPlane(point), equalsPoint(point.x, point.y));
    });

    test('sendVectorToPlane', () {
      final TMat2D s = [2, 0, 0, 0.5, 50, 50];
      final point = Point(1, 1);
      expect(sendVectorToPlane(point, s), equalsPoint(2, 0.5));
      expect(sendVectorToPlane(point, null, s), equalsPoint(0.5, 2));
      expect(
          sendVectorToPlane(point,
              createRotateMatrix(const TComposeMatrixArgs(angle: 90)), s),
          equalsPoint(-0.5, 2));
      expect(sendVectorToPlane(point, s, s), equalsPoint(point.x, point.y));
      expect(sendVectorToPlane(point), equalsPoint(point.x, point.y));
    });

    test('sendObjectToPlane', () {
      final TMat2D m = [6, math.sqrt1_2, 0, 3, 2, 1];
      final TMat2D m1 = [3, 0, 0, 2, 10, 4];
      final TMat2D m2 = [1, math.sqrt1_2, math.sqrt1_2, 4, 5, 6];
      final group = _NoCacheGroup();
      final group2 = Group();
      final obj = FabricObject();

      applyTransformToObject(obj, m);
      applyTransformToObject(group, m1);
      applyTransformToObject(group2, m2);

      obj.group = group;
      final actual = sendObjectToPlane(
        obj,
        group.calcTransformMatrix(),
        group2.calcTransformMatrix(),
      );
      expect(
        actual,
        equalsRoundedMatrix(multiplyTransformMatrices(
          invertTransform(group2.calcTransformMatrix()),
          group.calcTransformMatrix(),
        )),
      );
      expect(obj.calcOwnMatrix(),
          equalsRoundedMatrix(multiplyTransformMatrices(actual, m)));

      obj.group = group2;
      expect(
        obj.calcTransformMatrix(),
        equalsRoundedMatrix(multiplyTransformMatrices(
          multiplyTransformMatrices(group2.calcTransformMatrix(), actual),
          m,
        )),
      );

      //   sending to nowhere, no transform was applied
      expect(sendObjectToPlane(group2), equalsRoundedMatrix(iMatrix));
      expect(group2.calcOwnMatrix(), equalsRoundedMatrix(m2));
    });
  });
}
