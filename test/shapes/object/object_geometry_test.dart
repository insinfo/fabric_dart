// Port of fabric.js `src/shapes/Object/ObjectGeometry.spec.ts` (tests that do
// not require a (fake) canvas).
@TestOn('browser')
library;

import 'package:fabric_dart/src/constants.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:fabric_dart/src/shapes/rect.dart';
import 'package:test/test.dart';

Matcher _point(num x, num y) => isA<Point>()
    .having((p) => p.x, 'x', closeTo(x, 1e-9))
    .having((p) => p.y, 'y', closeTo(y, 1e-9));

/// JS `Number(value.toFixed(2))`.
double _fixed2(double v) => double.parse(v.toStringAsFixed(2));

void main() {
  group('ObjectGeometry', () {
    test('intersectsWithRectangle without zoom', () {
      final cObj = FabricObject(
          {'left': 100, 'top': 100, 'width': 100, 'height': 100});
      cObj.setCoords();
      expect(cObj.intersectsWithRect(Point(110, 100), Point(210, 200)), isTrue);
      expect(cObj.intersectsWithRect(Point(0, 0), Point(10, 10)), isFalse);
    });

    test('intersectsWithObject', () {
      final cObj = FabricObject(
          {'left': 100, 'top': 100, 'width': 100, 'height': 100})
        ..setCoords();
      final cObj2 = FabricObject(
          {'left': -50, 'top': -50, 'width': 200, 'height': 200})
        ..setCoords();
      expect(cObj.intersectsWithObject(cObj2), isTrue);
      expect(cObj2.intersectsWithObject(cObj), isTrue);

      final cObj3 = FabricObject(
          {'left': 399, 'top': 356, 'width': 13, 'height': 33})
        ..setCoords();
      expect(cObj.intersectsWithObject(cObj3), isFalse);
      expect(cObj3.intersectsWithObject(cObj), isFalse);

      final cObj4 = FabricObject(
          {'left': 100, 'top': 100, 'width': 200, 'height': 200})
        ..setCoords();
      expect(cObj4.intersectsWithObject(cObj), isTrue);
      expect(cObj.intersectsWithObject(cObj4), isTrue);
    });

    test('isContainedWithinRect', () {
      final cObj =
          FabricObject({'left': 25, 'top': 25, 'width': 10, 'height': 10})
            ..setCoords();
      expect(cObj.isContainedWithinRect(Point(10, 10), Point(100, 100)),
          isTrue);
      expect(cObj.isContainedWithinRect(Point(10, 10), Point(25, 25)), isFalse);
      expect(cObj.isContainedWithinRect(Point(100, 100), Point(110, 110)),
          isFalse);
    });

    test('intersectsWithRect', () {
      final object = FabricObject({
        'left': 20,
        'top': 25,
        'width': 40,
        'height': 50,
        'angle': 160,
      })
        ..setCoords();
      expect(object.intersectsWithRect(Point(-10, -10), Point(20, 30)), isTrue);
      expect(object.intersectsWithRect(Point(10, 15), Point(30, 35)), isFalse);
      expect(object.intersectsWithRect(Point(50, 60), Point(70, 80)), isFalse);
    });

    test('intersectsWithObject rotated', () {
      FabricObject make(Map<String, dynamic> o) => FabricObject(o)
        ..set({'originX': 'center', 'originY': 'center'})
        ..setCoords();
      final object = make({
        'left': 20,
        'top': 30,
        'width': 40,
        'height': 50,
        'angle': 230,
        'strokeWidth': 0,
      });
      final object1 = make({
        'left': 20,
        'top': 30,
        'width': 60,
        'height': 30,
        'angle': 10,
        'strokeWidth': 0,
      });
      final object2 = make({
        'left': 25,
        'top': 35,
        'width': 20,
        'height': 20,
        'angle': 50,
        'strokeWidth': 0,
      });
      final object3 = make({
        'left': 50,
        'top': 50,
        'width': 20,
        'height': 20,
        'angle': 0,
        'strokeWidth': 0,
      });
      expect(object.intersectsWithObject(object1), isTrue);
      expect(object.intersectsWithObject(object2), isTrue);
      expect(object.intersectsWithObject(object3), isFalse);
    });

    test('isContainedWithinObject', () {
      final object = FabricObject(
          {'left': 0, 'top': 0, 'width': 40, 'height': 40, 'angle': 0})
        ..setCoords();
      final object1 = FabricObject(
          {'left': 1, 'top': 1, 'width': 38, 'height': 38, 'angle': 0})
        ..setCoords();
      final object2 = FabricObject(
          {'left': 20, 'top': 20, 'width': 40, 'height': 40, 'angle': 0})
        ..setCoords();
      final object3 = FabricObject(
          {'left': 50, 'top': 50, 'width': 40, 'height': 40, 'angle': 0})
        ..setCoords();
      expect(object1.isContainedWithinObject(object), isTrue);
      expect(object2.isContainedWithinObject(object), isFalse);
      expect(object3.isContainedWithinObject(object), isFalse);
      object1.angle = 45;
      object1.setCoords();
      expect(object1.isContainedWithinObject(object), isFalse);

      final rect1 =
          Rect({'width': 50, 'height': 50, 'left': 50, 'top': 50})..setCoords();
      final rect2 = Rect(
          {'width': 100, 'height': 100, 'left': 100, 'top': 0, 'angle': 45})
        ..setCoords();
      expect(rect1.isContainedWithinObject(rect2), isFalse);
    });

    test('isContainedWithinRect rotated', () {
      final object = FabricObject(
          {'left': 40, 'top': 40, 'width': 40, 'height': 50, 'angle': 160})
        ..set({'originX': 'center', 'originY': 'center'})
        ..setCoords();
      expect(object.isContainedWithinRect(Point(0, 0), Point(80, 80)), isTrue);
      expect(object.isContainedWithinRect(Point(0, 0), Point(80, 60)), isFalse);
      expect(
          object.isContainedWithinRect(Point(80, 80), Point(90, 90)), isFalse);
    });

    test('containsPoint', () {
      final object = FabricObject({
        'left': 40,
        'top': 40,
        'width': 40,
        'height': 50,
        'angle': 160,
        'strokeWidth': 0,
      })
        ..set({'originX': 'center', 'originY': 'center'})
        ..setCoords();
      expect(object.containsPoint(Point(30, 30)), isTrue);
      expect(object.containsPoint(Point(60, 30)), isFalse);
      expect(object.containsPoint(Point(45, 65)), isFalse);
      expect(object.containsPoint(Point(15, 40)), isFalse);
      expect(object.containsPoint(Point(30, 15)), isFalse);
    });

    test('transformMatrixKey depends from properties', () {
      final cObj = FabricObject({
        'left': -10,
        'top': -10,
        'width': 30,
        'height': 40,
        'strokeWidth': 0,
      });
      final key1 = cObj.transformMatrixKey();
      cObj.left = 5;
      final key2 = cObj.transformMatrixKey();
      cObj.left = -10;
      final key3 = cObj.transformMatrixKey();
      cObj.width = 5;
      final key4 = cObj.transformMatrixKey();
      expect(key1, isNot(equals(key2)));
      expect(key1, equals(key3));
      expect(key4, isNot(equals(key2)));
      expect(key4, isNot(equals(key1)));
      expect(key4, isNot(equals(key3)));
    });

    test('transformMatrixKey depends from originX/originY', () {
      final cObj = FabricObject({
        'left': -10,
        'top': -10,
        'width': 30,
        'height': 40,
        'strokeWidth': 0,
        'originX': 'left',
        'originY': 'top',
      });
      final key1 = cObj.transformMatrixKey();
      cObj.originX = 'center';
      final key2 = cObj.transformMatrixKey();
      cObj.originY = 'center';
      final key3 = cObj.transformMatrixKey();
      expect(key1, isNot(equals(key2)));
      expect(key1, isNot(equals(key3)));
      expect(key2, isNot(equals(key3)));
    });

    test('calcTransformMatrix with no group', () {
      final cObj = FabricObject({'width': 10, 'height': 15, 'strokeWidth': 0});
      cObj.top = 0;
      cObj.left = 0;
      cObj.scaleX = 2;
      cObj.scaleY = 3;
      expect(cObj.calcTransformMatrix(), equals(cObj.calcOwnMatrix()));
    });

    test('calcOwnMatrix', () {
      final cObj = FabricObject({
        'width': 10,
        'height': 15,
        'strokeWidth': 0,
        'originX': LEFT,
        'originY': TOP,
      });
      cObj.top = 0;
      cObj.left = 0;
      expect(cObj.calcOwnMatrix(), equals([1, 0, 0, 1, 5, 7.5]));
      cObj.scaleX = 2;
      cObj.scaleY = 3;
      expect(cObj.calcOwnMatrix(), equals([2, 0, 0, 3, 10, 22.5]));
      cObj.skewX = 45;
      expect(cObj.calcOwnMatrix(),
          equals([2, 0, 1.9999999999999998, 3, 25, 22.5]));
      cObj.skewY = 30;
      expect(
          cObj.calcOwnMatrix(),
          equals([
            3.1547005383792515,
            1.7320508075688772,
            1.9999999999999998,
            3,
            30.773502691896255,
            31.160254037844386,
          ]));
      cObj.angle = 38;
      expect(
          cObj.calcOwnMatrix(),
          equals([
            1.4195809931249126,
            3.3071022498267006,
            -0.2709629187635314,
            3.595355211471482,
            5.065683074898075,
            43.50067533516962,
          ]));
      cObj.flipX = true;
      expect(
          cObj.calcOwnMatrix(),
          equals([
            -3.552294904178618,
            -0.5773529255117364,
            -3.4230059331904186,
            1.1327093101688495,
            5.065683074898075,
            43.50067533516962,
          ]));
      cObj.flipY = true;
      expect(
          cObj.calcOwnMatrix(),
          equals([
            -1.4195809931249126,
            -3.3071022498267006,
            0.2709629187635314,
            -3.595355211471482,
            5.065683074898075,
            43.50067533516962,
          ]));
    });

    test('calcOwnMatrix is cached', () {
      final cObj = FabricObject({
        'width': 10,
        'height': 15,
        'strokeWidth': 0,
        'originX': LEFT,
        'originY': TOP,
      });
      cObj.scaleX = 2;
      cObj.scaleY = 3;
      final expectedMatrix = cObj.calcOwnMatrix();
      expect(expectedMatrix, equals([2, 0, 0, 3, 10, 22.5]));
      expect(identical(cObj.calcOwnMatrix(), expectedMatrix), isTrue);
    });

    test('scaleToWidth', () {
      final cObj = FabricObject({'width': 560, 'strokeWidth': 0});
      cObj.scaleToWidth(100);
      expect(cObj.getScaledWidth(), 100);
      expect(cObj.get('scaleX'), 100 / 560);
    });

    test('scaleToHeight', () {
      final cObj = FabricObject({'height': 560, 'strokeWidth': 0});
      cObj.scaleToHeight(100);
      expect(cObj.getScaledHeight(), 100);
      expect(cObj.get('scaleY'), 100 / 560);
    });

    test('scaleToWidth on rotated object', () {
      final obj =
          FabricObject({'height': 100, 'width': 100, 'strokeWidth': 0});
      obj.rotate(45);
      obj.scaleToWidth(200);
      expect(obj.getBoundingRect().width.round(), 200);
    });

    test('scaleToHeight on rotated object', () {
      final obj =
          FabricObject({'height': 100, 'width': 100, 'strokeWidth': 0});
      obj.rotate(45);
      obj.scaleToHeight(300);
      expect(obj.getBoundingRect().height.round(), 300);
    });

    test('getBoundingRect with absolute coords', () {
      final cObj = FabricObject({
        'strokeWidth': 0,
        'width': 10,
        'height': 10,
        'top': 11,
        'left': 10,
      });
      cObj.setCoords();
      final boundingRect = cObj.getBoundingRect();
      expect(boundingRect.left, 5);
      expect(boundingRect.width, 10);
      expect(boundingRect.height, 10);
    });

    test('getBoundingRect', () {
      final cObj = FabricObject({'strokeWidth': 0});
      cObj.setCoords();
      var boundingRect = cObj.getBoundingRect();
      expect(boundingRect.left, 0);
      expect(boundingRect.top, 0);
      expect(boundingRect.width, 0);
      expect(boundingRect.height, 0);
      cObj
        ..set('width', 123)
        ..setCoords();
      boundingRect = cObj.getBoundingRect();
      expect(boundingRect.left, -61.5);
      expect(boundingRect.top, 0);
      expect(boundingRect.width, 123);
      expect(boundingRect.height, 0);

      cObj.set('height', 167);
      cObj.setCoords();
      boundingRect = cObj.getBoundingRect();
      expect(boundingRect.left, -61.5);
      expect(boundingRect.top, -83.5);
      expect(boundingRect.width, 123);
      expect(boundingRect.height, 167);

      cObj.scale(2);
      cObj.setCoords();
      boundingRect = cObj.getBoundingRect();
      expect(boundingRect.left, -123);
      expect(boundingRect.top, -167);
      expect(boundingRect.width, 246);
      expect(boundingRect.height, 334);
    });

    test('getBoundingRect with stroke', () {
      final cObj = FabricObject();
      cObj.setCoords();
      var boundingRect = cObj.getBoundingRect();
      expect(_fixed2(boundingRect.left), -0.5);
      expect(_fixed2(boundingRect.top), -0.5);
      expect(_fixed2(boundingRect.width), 1);
      expect(_fixed2(boundingRect.height), 1);

      cObj.set('width', 123);
      cObj.setCoords();
      boundingRect = cObj.getBoundingRect();
      expect(_fixed2(boundingRect.left), -62);
      expect(_fixed2(boundingRect.top), -0.5);
      expect(_fixed2(boundingRect.width), 124);
      expect(_fixed2(boundingRect.height), 1);

      cObj.set('height', 167);
      cObj.setCoords();
      boundingRect = cObj.getBoundingRect();
      expect(_fixed2(boundingRect.left), -62);
      expect(_fixed2(boundingRect.top), -84);
      expect(_fixed2(boundingRect.width), 124);
      expect(_fixed2(boundingRect.height), 168);

      cObj.scale(2);
      cObj.setCoords();
      boundingRect = cObj.getBoundingRect();
      expect(_fixed2(boundingRect.left), -124);
      expect(_fixed2(boundingRect.top), -168);
      expect(_fixed2(boundingRect.width), 248);
      expect(_fixed2(boundingRect.height), 336);
    });

    test('getScaledWidth', () {
      final cObj = FabricObject();
      expect(cObj.getScaledWidth(), 0 + cObj.strokeWidth);
      cObj.set('width', 123);
      expect(cObj.getScaledWidth(), 123 + cObj.strokeWidth);
      cObj.set('scaleX', 2);
      expect(cObj.getScaledWidth(), 246 + cObj.strokeWidth * 2);
    });

    test('getScaledHeight', () {
      final cObj = FabricObject({'strokeWidth': 0});
      expect(cObj.getScaledHeight(), 0);
      cObj.set('height', 123);
      expect(cObj.getScaledHeight(), 123);
      cObj.set('scaleY', 2);
      expect(cObj.getScaledHeight(), 246);
    });

    test('_constrainScale', () {
      final cObj = FabricObject({'width': 10, 'height': 15, 'strokeWidth': 0});
      cObj.set('scaleX', 0);
      expect(cObj.scaleX, 0.0001);
      cObj.set('scaleY', 0);
      expect(cObj.scaleY, 0.0001);
      cObj.minScaleLimit = 3;
      cObj.set('scaleY', 0);
      expect(cObj.scaleY, 3);
    });

    test('negative scale flips', () {
      final cObj = FabricObject();
      cObj.set('scaleX', -2);
      expect(cObj.scaleX, 2);
      expect(cObj.flipX, isTrue);
      cObj.set('scaleY', -3);
      expect(cObj.scaleY, 3);
      expect(cObj.flipY, isTrue);
    });

    test('getCoords return coordinate of object in scene coordinate.', () {
      final cObj = FabricObject({
        'width': 10,
        'height': 15,
        'strokeWidth': 2,
        'top': 38.5,
        'left': 46,
      });
      final coords = cObj.getCoords();
      expect(coords[0], _point(40, 30));
      expect(coords[1], _point(52, 30));
      expect(coords[2], _point(52, 47));
      expect(coords[3], _point(40, 47));

      cObj.left += 5;
      final newCoords = cObj.getCoords();
      expect(newCoords[0], _point(40, 30));
      expect(newCoords[1], _point(52, 30));
      expect(newCoords[2], _point(52, 47));
      expect(newCoords[3], _point(40, 47));

      cObj.setCoords();
      final updatedCoords = cObj.getCoords();
      expect(updatedCoords[0], _point(45, 30));
      expect(updatedCoords[1], _point(57, 30));
      expect(updatedCoords[2], _point(57, 47));
      expect(updatedCoords[3], _point(45, 47));
    });

    test('getCoords with skewX', () {
      final cObj = FabricObject({
        'width': 10,
        'height': 15,
        'strokeWidth': 2,
        'top': 30,
        'left': 49,
        'skewX': 45,
      });
      final coords = cObj.getCoords();
      expect(coords[0], _point(34.5, 21.5));
      expect(coords[1], _point(63.5, 21.5));
      expect(coords[2], _point(63.5, 38.5));
      expect(coords[3], _point(34.5, 38.5));
    });

    test('getCoords with skewY', () {
      final cObj = FabricObject({
        'width': 10,
        'height': 15,
        'strokeWidth': 2,
        'top': 30,
        'left': 40,
        'skewY': 45,
      });
      final coords = cObj.getCoords();
      expect(coords[0], _point(34, 15.5));
      expect(coords[1], _point(46, 15.5));
      expect(coords[2], _point(46, 44.5));
      expect(coords[3], _point(34, 44.5));
    });

    test('getCoords with skewY skewX angle', () {
      final cObj = FabricObject({
        'width': 10,
        'height': 15,
        'strokeWidth': 2,
        'top': 30,
        'left': 40,
        'skewY': 45,
        'skewX': 30,
        'angle': 90,
      });
      final coords = cObj.getCoords();
      expect(coords[0], _point(54.5, 15.628421096750428));
      expect(coords[1], _point(54.5, 44.37157890324957));
      expect(coords[2], _point(25.5, 44.37157890324957));
      expect(coords[3], _point(25.5, 15.628421096750428));
    });

    test('setPositionByOrigin / getPositionByOrigin', () {
      final cObj = FabricObject({
        'width': 10,
        'height': 20,
        'strokeWidth': 0,
        'left': 50,
        'top': 50,
      });
      expect(cObj.getPositionByOrigin(LEFT, TOP), _point(45, 40));
      cObj.setPositionByOrigin(Point(0, 0), LEFT, TOP);
      expect(cObj.left, 5);
      expect(cObj.top, 10);
      expect(cObj.getRelativeCenterPoint(), _point(5, 10));
    });
  });
}
