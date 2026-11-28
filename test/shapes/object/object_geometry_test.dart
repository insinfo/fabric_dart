// Port of fabric.js `src/shapes/Object/ObjectGeometry.spec.ts`
// (+ `__snapshots__/ObjectGeometry.spec.ts.snap`).
@TestOn('browser')
library;

import 'package:fabric_dart/src/canvas/static_canvas.dart';
import 'package:fabric_dart/src/constants.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:fabric_dart/src/shapes/rect.dart';
import 'package:fabric_dart/src/util/misc/to_fixed.dart';
import 'package:test/test.dart';

import '../../support/matchers.dart';

/// TS partial canvas mock `{ viewportTransform, getZoom }`: a real
/// StaticCanvas with that viewport transform (`getZoom()` reads
/// `viewportTransform[0]`, which matches every mock of this spec).
StaticCanvas _partialCanvas([List<double>? viewportTransform]) {
  final canvas = StaticCanvas(null, {'enableRetinaScaling': false});
  if (viewportTransform != null) {
    canvas.viewportTransform = viewportTransform;
  }
  return canvas;
}

/// JS `Number(value.toFixed(2))`.
double _fixed2(double v) => toFixed(v, 2);

void main() {
  group('fabric.ObjectGeometry', () {
    final canvas = StaticCanvas(null, {'enableRetinaScaling': false});

    test('intersectsWithRectangle without zoom', () {
      final cObj = FabricObject({
        'left': 100,
        'top': 100,
        'width': 100,
        'height': 100,
      });
      cObj.setCoords();

      final point1 = Point(110, 100),
          point2 = Point(210, 200),
          point3 = Point(0, 0),
          point4 = Point(10, 10);

      expect(cObj.intersectsWithRect(point1, point2), isTrue);
      expect(cObj.intersectsWithRect(point3, point4), isFalse);
    });

    test('intersectsWithRectangle with zoom', () {
      final cObj = Rect({'left': 20, 'top': 20, 'width': 20, 'height': 20});
      canvas.add([cObj]);
      canvas.viewportTransform = [2, 0, 0, 2, 0, 0];
      cObj.setCoords();
      canvas.calcViewportBoundaries();

      final point1 = Point(5, 5),
          point2 = Point(15, 15),
          point3 = Point(25, 25),
          point4 = Point(35, 35);

      expect(cObj.intersectsWithRect(point1, point2), isTrue,
          reason: 'Does intersect also with a 2x zoom');
      expect(cObj.intersectsWithRect(point3, point4), isTrue,
          reason: 'Does intersect also with a 2x zoom');
    });

    test('intersectsWithObject', () {
      final cObj = FabricObject({
        'left': 100,
        'top': 100,
        'width': 100,
        'height': 100,
      });
      cObj.setCoords();

      final cObj2 = FabricObject({
        'left': -50,
        'top': -50,
        'width': 200,
        'height': 200,
      });
      cObj2.setCoords();
      expect(cObj.intersectsWithObject(cObj2), isTrue,
          reason: 'cobj2 does intersect with cobj');
      expect(cObj2.intersectsWithObject(cObj), isTrue,
          reason: 'cobj2 does intersect with cobj');

      final cObj3 = FabricObject({
        'left': 399,
        'top': 356,
        'width': 13,
        'height': 33,
      });
      cObj3.setCoords();
      expect(cObj.intersectsWithObject(cObj3), isFalse,
          reason: 'cobj3 does not intersect with cobj (external)');
      expect(cObj3.intersectsWithObject(cObj), isFalse,
          reason: 'cobj3 does not intersect with cobj (external)');

      final cObj4 = FabricObject({
        'left': 100,
        'top': 100,
        'width': 200,
        'height': 200,
      });
      cObj4.setCoords();
      expect(cObj4.intersectsWithObject(cObj), isTrue,
          reason: 'overlapping objects are considered intersecting');
      expect(cObj.intersectsWithObject(cObj4), isTrue,
          reason: 'overlapping objects are considered intersecting');
    });

    test('isContainedWithinRect', () {
      final cObj =
          FabricObject({'left': 25, 'top': 25, 'width': 10, 'height': 10});
      cObj.setCoords();

      // fully contained
      expect(
          cObj.isContainedWithinRect(Point(10, 10), Point(100, 100)), isTrue);
      // only intersects
      expect(cObj.isContainedWithinRect(Point(10, 10), Point(25, 25)), isFalse);
      // doesn't intersect
      expect(cObj.isContainedWithinRect(Point(100, 100), Point(110, 110)),
          isFalse);
    });

    test('isContainedWithinRect with zoom', () {
      final cObj = Rect({'left': 25, 'top': 25, 'width': 10, 'height': 10});
      canvas.add([cObj]);
      canvas.viewportTransform = [2, 0, 0, 2, 0, 0];
      cObj.setCoords();
      canvas.calcViewportBoundaries();

      // fully contained
      expect(
          cObj.isContainedWithinRect(Point(10, 10), Point(100, 100)), isTrue);
      // only intersects
      expect(cObj.isContainedWithinRect(Point(10, 10), Point(25, 25)), isFalse);
      // doesn't intersect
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
      });
      final point1 = Point(-10, -10);
      final point2 = Point(20, 30);
      final point3 = Point(10, 15);
      final point4 = Point(30, 35);
      final point5 = Point(50, 60);
      final point6 = Point(70, 80);

      object.setCoords();

      // object and area intersects
      expect(object.intersectsWithRect(point1, point2), isTrue);
      // area is contained in object (no intersection)
      expect(object.intersectsWithRect(point3, point4), isFalse);
      // area is outside of object (no intersection)
      expect(object.intersectsWithRect(point5, point6), isFalse);
    });

    test('intersectsWithObject', () {
      final object = FabricObject({
        'left': 20,
        'top': 30,
        'width': 40,
        'height': 50,
        'angle': 230,
        'strokeWidth': 0,
      });
      final object1 = FabricObject({
        'left': 20,
        'top': 30,
        'width': 60,
        'height': 30,
        'angle': 10,
        'strokeWidth': 0,
      });
      final object2 = FabricObject({
        'left': 25,
        'top': 35,
        'width': 20,
        'height': 20,
        'angle': 50,
        'strokeWidth': 0,
      });
      final object3 = FabricObject({
        'left': 50,
        'top': 50,
        'width': 20,
        'height': 20,
        'angle': 0,
        'strokeWidth': 0,
      });

      object
        ..set({'originX': 'center', 'originY': 'center'})
        ..setCoords();
      object1
        ..set({'originX': 'center', 'originY': 'center'})
        ..setCoords();
      object2
        ..set({'originX': 'center', 'originY': 'center'})
        ..setCoords();
      object3
        ..set({'originX': 'center', 'originY': 'center'})
        ..setCoords();

      expect(object.intersectsWithObject(object1), isTrue,
          reason: 'object and object1 intersects');
      expect(object.intersectsWithObject(object2), isTrue,
          reason: 'object2 is contained in object');
      expect(object.intersectsWithObject(object3), isFalse,
          reason: 'object3 is outside of object (no intersection)');
    });

    test('isContainedWithinObject', () {
      final object = FabricObject({
        'left': 0,
        'top': 0,
        'width': 40,
        'height': 40,
        'angle': 0,
      });
      final object1 = FabricObject({
        'left': 1,
        'top': 1,
        'width': 38,
        'height': 38,
        'angle': 0,
      });
      final object2 = FabricObject({
        'left': 20,
        'top': 20,
        'width': 40,
        'height': 40,
        'angle': 0,
      });
      final object3 = FabricObject({
        'left': 50,
        'top': 50,
        'width': 40,
        'height': 40,
        'angle': 0,
      });

      object.setCoords();
      object1.setCoords();
      object2.setCoords();
      object3.setCoords();

      expect(object1.isContainedWithinObject(object), isTrue,
          reason: 'object1 is fully contained within object');
      expect(object2.isContainedWithinObject(object), isFalse,
          reason: 'object2 intersects object (not fully contained)');
      expect(object3.isContainedWithinObject(object), isFalse,
          reason: 'object3 is outside of object (not fully contained)');
      object1.angle = 45;
      object1.setCoords();
      expect(object1.isContainedWithinObject(object), isFalse,
          reason: 'object1 rotated is not contained within object');

      final rect1 = Rect({
        'width': 50,
        'height': 50,
        'left': 50,
        'top': 50,
      });

      final rect2 = Rect({
        'width': 100,
        'height': 100,
        'left': 100,
        'top': 0,
        'angle': 45,
      });
      rect1.setCoords();
      rect2.setCoords();
      expect(rect1.isContainedWithinObject(rect2), isFalse,
          reason: 'rect1 rotated is not contained within rect2');
    });

    test('isContainedWithinRect', () {
      final object = FabricObject({
        'left': 40,
        'top': 40,
        'width': 40,
        'height': 50,
        'angle': 160,
      });
      final point1 = Point(0, 0);
      final point2 = Point(80, 80);
      final point3 = Point(0, 0);
      final point4 = Point(80, 60);
      final point5 = Point(80, 80);
      final point6 = Point(90, 90);

      object
        ..set({'originX': 'center', 'originY': 'center'})
        ..setCoords();

      // area is contained in object (no intersection)
      expect(object.isContainedWithinRect(point1, point2), isTrue);
      // object and area intersects
      expect(object.isContainedWithinRect(point3, point4), isFalse);
      // area is outside of object (no intersection)
      expect(object.isContainedWithinRect(point5, point6), isFalse);
    });

    test('containsPoint', () {
      final object = FabricObject({
        'left': 40,
        'top': 40,
        'width': 40,
        'height': 50,
        'angle': 160,
        'strokeWidth': 0,
      });
      final point1 = Point(30, 30);
      final point2 = Point(60, 30);
      final point3 = Point(45, 65);
      final point4 = Point(15, 40);
      final point5 = Point(30, 15);

      object
        ..set({'originX': 'center', 'originY': 'center'})
        ..setCoords();

      // point1 is contained in object
      expect(object.containsPoint(point1), isTrue);
      // point2 is outside of object (right)
      expect(object.containsPoint(point2), isFalse);
      // point3 is outside of object (bottom)
      expect(object.containsPoint(point3), isFalse);
      // point4 is outside of object (left)
      expect(object.containsPoint(point4), isFalse);
      // point5 is outside of object (top)
      expect(object.containsPoint(point5), isFalse);
    });

    test('setCoords', () {
      final cObj = FabricObject({
        'left': 200,
        'top': 200,
        'width': 100,
        'height': 100,
        'strokeWidth': 0,
        // fake canvas
        'canvas': _partialCanvas(),
      });
      cObj.setCoords();
      expect(cObj.oCoords['tl']!.x, 150);
      expect(cObj.oCoords['tl']!.y, 150);
      expect(cObj.oCoords['tr']!.x, 250);
      expect(cObj.oCoords['tr']!.y, 150);
      expect(cObj.oCoords['bl']!.x, 150);
      expect(cObj.oCoords['bl']!.y, 250);
      expect(cObj.oCoords['br']!.x, 250);
      expect(cObj.oCoords['br']!.y, 250);
      expect(cObj.oCoords['mtr']!.x, 200);
      expect(cObj.oCoords['mtr']!.y, 110);

      cObj
        ..set('left', 300)
        ..set('top', 300);

      // coords should still correspond to initial one, even after invoking `set`
      expect(cObj.oCoords['tl']!.x, 150);
      expect(cObj.oCoords['tl']!.y, 150);
      expect(cObj.oCoords['tr']!.x, 250);
      expect(cObj.oCoords['tr']!.y, 150);
      expect(cObj.oCoords['bl']!.x, 150);
      expect(cObj.oCoords['bl']!.y, 250);
      expect(cObj.oCoords['br']!.x, 250);
      expect(cObj.oCoords['br']!.y, 250);
      expect(cObj.oCoords['mtr']!.x, 200);
      expect(cObj.oCoords['mtr']!.y, 110);

      // recalculate coords
      cObj.setCoords();

      // check that coords are now updated
      expect(cObj.oCoords['tl']!.x, 250);
      expect(cObj.oCoords['tl']!.y, 250);
      expect(cObj.oCoords['tr']!.x, 350);
      expect(cObj.oCoords['tr']!.y, 250);
      expect(cObj.oCoords['bl']!.x, 250);
      expect(cObj.oCoords['bl']!.y, 350);
      expect(cObj.oCoords['br']!.x, 350);
      expect(cObj.oCoords['br']!.y, 350);
      expect(cObj.oCoords['mtr']!.x, 300);
      expect(cObj.oCoords['mtr']!.y, 210);

      cObj.set('padding', 25);
      cObj.setCoords();
      // coords should still correspond to initial one, even after invoking `set`
      expect(cObj.oCoords['tl']!.x, 225, reason: 'setCoords tl.x padding');
      expect(cObj.oCoords['tl']!.y, 225, reason: 'setCoords tl.y padding');
      expect(cObj.oCoords['tr']!.x, 375, reason: 'setCoords tr.x padding');
      expect(cObj.oCoords['tr']!.y, 225, reason: 'setCoords tr.y padding');
      expect(cObj.oCoords['bl']!.x, 225, reason: 'setCoords bl.x padding');
      expect(cObj.oCoords['bl']!.y, 375, reason: 'setCoords bl.y padding');
      expect(cObj.oCoords['br']!.x, 375, reason: 'setCoords br.x padding');
      expect(cObj.oCoords['br']!.y, 375, reason: 'setCoords br.y padding');
      expect(cObj.oCoords['mtr']!.x, 300, reason: 'setCoords mtr.x padding');
      expect(cObj.oCoords['mtr']!.y, 185, reason: 'setCoords mtr.y padding');
    });

    test('setCoords and aCoords', () {
      final cObj = FabricObject({
        'left': 200,
        'top': 200,
        'width': 100,
        'height': 100,
        'strokeWidth': 0,
      });
      cObj.canvas = _partialCanvas([2, 0, 0, 2, 0, 0]);
      cObj.setCoords();

      const vptReason = 'oCoords are modified by viewportTransform';
      expect(cObj.oCoords['tl']!.x, 300, reason: '$vptReason tl.x');
      expect(cObj.oCoords['tl']!.y, 300, reason: '$vptReason tl.y');
      expect(cObj.oCoords['tr']!.x, 500, reason: '$vptReason tr.x');
      expect(cObj.oCoords['tr']!.y, 300, reason: '$vptReason tr.y');
      expect(cObj.oCoords['bl']!.x, 300, reason: '$vptReason bl.x');
      expect(cObj.oCoords['bl']!.y, 500, reason: '$vptReason bl.y');
      expect(cObj.oCoords['br']!.x, 500, reason: '$vptReason br.x');
      expect(cObj.oCoords['br']!.y, 500, reason: '$vptReason br.y');
      expect(cObj.oCoords['mtr']!.x, 400, reason: '$vptReason mtr.x');
      expect(cObj.oCoords['mtr']!.y, 260, reason: '$vptReason mtr.y');

      const aReason = 'aCoords do not interfere with viewportTransform';
      expect(cObj.aCoords!.tl.x, 150, reason: aReason);
      expect(cObj.aCoords!.tl.y, 150, reason: aReason);
      expect(cObj.aCoords!.tr.x, 250, reason: aReason);
      expect(cObj.aCoords!.tr.y, 150, reason: aReason);
      expect(cObj.aCoords!.bl.x, 150, reason: aReason);
      expect(cObj.aCoords!.bl.y, 250, reason: aReason);
      expect(cObj.aCoords!.br.x, 250, reason: aReason);
      expect(cObj.aCoords!.br.y, 250, reason: aReason);
    });

    test('isOnScreen', () {
      final cObj = FabricObject({
        'left': 100,
        'top': 100,
        'width': 100,
        'height': 100,
        'strokeWidth': 0,
      });
      canvas.viewportTransform = [1, 0, 0, 1, 0, 0];
      canvas.calcViewportBoundaries();
      cObj.canvas = canvas;
      cObj.setCoords();
      expect(cObj.isOnScreen(), isTrue);
      cObj.top = 1000;
      expect(cObj.isOnScreen(), isTrue);
      cObj.setCoords();
      expect(cObj.isOnScreen(), isFalse);
      canvas.setZoom(0.1);
      cObj.setCoords();
      expect(cObj.isOnScreen(), isTrue);
    });

    test('isOnScreen flipped vpt', () {
      final cObj = FabricObject({
        'left': 0,
        'top': 0,
        'width': 100,
        'height': 100,
        'strokeWidth': 0,
      });
      canvas.viewportTransform = [-1, 0, 0, -1, 0, 0];
      canvas.calcViewportBoundaries();
      cObj.canvas = canvas;
      cObj.setCoords();
      expect(cObj.isOnScreen(), isTrue);
      cObj.top = 1000;
      expect(cObj.isOnScreen(), isTrue);
      cObj.setCoords();
      expect(cObj.isOnScreen(), isFalse);
      canvas.setZoom(0.1);
      cObj.setCoords();
      expect(cObj.isOnScreen(), isTrue);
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

    test('isOnScreen with object that include canvas', () {
      final cObj = FabricObject({
        'left': -10,
        'top': -10,
        'width': canvas.getWidth() + 100,
        'height': canvas.getHeight(),
        'strokeWidth': 0,
      });
      canvas.viewportTransform = [1, 0, 0, 1, 0, 0];
      canvas.calcViewportBoundaries();
      cObj.canvas = canvas;
      cObj.setCoords();
      expect(cObj.isOnScreen(), isTrue);
      cObj.top = -1000;
      cObj.left = -1000;
      cObj.setCoords();
      expect(cObj.isOnScreen(), isFalse);
    });

    test('isOnScreen with object that is in top left corner of canvas', () {
      final cObj = Rect({
        'left': -21.56,
        'top': 14.23,
        'width': 50,
        'height': 50,
        'angle': 314.57,
      });
      canvas.viewportTransform = [1, 0, 0, 1, 0, 0];
      canvas.calcViewportBoundaries();
      cObj.canvas = canvas;
      cObj.setCoords();
      expect(cObj.isOnScreen(), isTrue);
      cObj.top -= 20;
      cObj.left -= 20;
      cObj.setCoords();
      expect(cObj.isOnScreen(), isFalse);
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

    test('scaleToWidth with zoom', () {
      final cObj = FabricObject({'width': 560, 'strokeWidth': 0});
      cObj.canvas = _partialCanvas([2, 0, 0, 2, 0, 0]);
      cObj.scaleToWidth(100);
      expect(cObj.getScaledWidth(), 100,
          reason: 'is not influenced by zoom - width');
      expect(cObj.get('scaleX'), 100 / 560);
    });

    test('scaleToHeight', () {
      final cObj = FabricObject({'height': 560, 'strokeWidth': 0});
      cObj.scaleToHeight(100);
      expect(cObj.getScaledHeight(), 100);
      expect(cObj.get('scaleY'), 100 / 560);
    });

    test('scaleToHeight with zoom', () {
      final cObj = FabricObject({'height': 560, 'strokeWidth': 0});
      cObj.canvas = _partialCanvas([2, 0, 0, 2, 0, 0]);
      cObj.scaleToHeight(100);
      expect(cObj.getScaledHeight(), 100,
          reason: 'is not influenced by zoom - height');
      expect(cObj.get('scaleY'), 100 / 560);
    });

    test('scaleToWidth on rotated object', () {
      final obj = FabricObject({'height': 100, 'width': 100, 'strokeWidth': 0});
      obj.rotate(45);
      obj.scaleToWidth(200);
      expect(jsRound(obj.getBoundingRect().width), 200);
    });

    test('scaleToHeight on rotated object', () {
      final obj = FabricObject({'height': 100, 'width': 100, 'strokeWidth': 0});
      obj.rotate(45);
      obj.scaleToHeight(300);
      expect(jsRound(obj.getBoundingRect().height), 300);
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
      var boundingRect = cObj.getBoundingRect();
      expect(boundingRect.left, 5,
          reason: 'gives the bounding rect left with absolute coords');
      expect(boundingRect.width, 10,
          reason: 'gives the bounding rect width with absolute coords');
      expect(boundingRect.height, 10,
          reason: 'gives the bounding rect height with absolute coords');
      cObj.canvas = _partialCanvas([2, 0, 0, 2, 0, 0]);
      cObj.setCoords();
      boundingRect = cObj.getBoundingRect();
      expect(boundingRect.left, 5,
          reason:
              'gives the bounding rect left with absolute coords, regardless of vpt');
      expect(boundingRect.width, 10,
          reason:
              'gives the bounding rect width with absolute coords, regardless of vpt');
      expect(boundingRect.height, 10,
          reason:
              'gives the bounding rect height with absolute coords, regardless of vpt');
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

    test('scale', () {
      final cObj = FabricObject({'width': 10, 'height': 15, 'strokeWidth': 0});
      // TS: `typeof cObj.scale === 'function'`
      expect(cObj.scale, isA<Function>());
    });

    test('_constrainScale', () {
      final cObj = FabricObject({'width': 10, 'height': 15, 'strokeWidth': 0});
      expect(cObj.$constrainScale, isA<Function>());
      cObj.set('scaleX', 0);
      expect(cObj.scaleX, 0.0001);
      cObj.set('scaleY', 0);
      expect(cObj.scaleY, 0.0001);
      cObj.minScaleLimit = 3;
      cObj.set('scaleY', 0);
      expect(cObj.scaleY, 3);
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
      expect(coords[0], equalsPoint(40, 30));
      expect(coords[1], equalsPoint(52, 30));
      expect(coords[2], equalsPoint(52, 47));
      expect(coords[3], equalsPoint(40, 47));

      cObj.left += 5;
      final newCoords = cObj.getCoords();
      expect(newCoords[0], equalsPoint(40, 30));
      expect(newCoords[1], equalsPoint(52, 30));
      expect(newCoords[2], equalsPoint(52, 47));
      expect(newCoords[3], equalsPoint(40, 47));

      cObj.setCoords();
      final updatedCoords = cObj.getCoords();
      expect(updatedCoords[0], equalsPoint(45, 30));
      expect(updatedCoords[1], equalsPoint(57, 30));
      expect(updatedCoords[2], equalsPoint(57, 47));
      expect(updatedCoords[3], equalsPoint(45, 47));
    });

    test(
        'getCoords return coordinate of object in scene coordinates and is not affected by viewport',
        () {
      final cObj = FabricObject({
        'width': 10,
        'height': 15,
        'strokeWidth': 2,
        'top': 38.5,
        'left': 46,
      });
      cObj.canvas = _partialCanvas([2, 0, 0, 2, 35, 35]);
      final coords = cObj.getCoords();
      expect(coords[0], equalsPoint(40, 30));
      expect(coords[1], equalsPoint(52, 30));
      expect(coords[2], equalsPoint(52, 47));
      expect(coords[3], equalsPoint(40, 47));
    });

    test('getCoords with angle', () {
      final cObj = FabricObject({
        'width': 10,
        'height': 15,
        'strokeWidth': 2,
        'top': 30,
        'left': 40,
        'angle': 20,
      });
      // the viewport is non influent.
      cObj.canvas = _partialCanvas([2, 0, 0, 2, 35, 25]);
      final coords = cObj.getCoords();
      // snapshot `fabric.ObjectGeometry > getCoords with angle 1`
      expect(coords, [
        equalsPoint(37.269015493552736, 19.960491863365768),
        equalsPoint(48.545326942983635, 24.064733583273792),
        equalsPoint(42.730984506447264, 40.03950813663423),
        equalsPoint(31.454673057016365, 35.93526641672621),
      ]);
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
      // the viewport is non influent.
      cObj.canvas = _partialCanvas([2, 0, 0, 2, 35, 25]);
      final coords = cObj.getCoords();
      expect(coords, [
        equalsPoint(34.5, 21.5),
        equalsPoint(63.5, 21.5),
        equalsPoint(63.5, 38.5),
        equalsPoint(34.5, 38.5),
      ]);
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
      // the viewport is non influent.
      cObj.canvas = _partialCanvas([2, 0, 0, 2, 35, 25]);
      final coords = cObj.getCoords();
      expect(coords, [
        equalsPoint(34, 15.5),
        equalsPoint(46, 15.5),
        equalsPoint(46, 44.5),
        equalsPoint(34, 44.5),
      ]);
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
      // the viewport is non influent.
      cObj.canvas = _partialCanvas([2, 0, 0, 2, 35, 25]);
      final coords = cObj.getCoords();
      expect(coords, [
        equalsPoint(54.5, 15.628421096750428),
        equalsPoint(54.5, 44.37157890324957),
        equalsPoint(25.5, 44.37157890324957),
        equalsPoint(25.5, 15.628421096750428),
      ]);
    });

    test('isPartiallyOnScreen', () {
      final cObj = FabricObject({
        'left': 100,
        'top': 100,
        'width': 100,
        'height': 100,
        'strokeWidth': 0,
      });
      canvas.viewportTransform = [1, 0, 0, 1, 0, 0];
      canvas.calcViewportBoundaries();
      cObj.canvas = canvas;
      cObj.left = -10;
      cObj.top = -10;
      cObj.setCoords();
      expect(cObj.isPartiallyOnScreen(), isTrue,
          reason: 'object is partially onScreen');
      cObj.left = -60;
      cObj.top = -60;
      cObj.setCoords();
      expect(cObj.isPartiallyOnScreen(), isFalse,
          reason: 'object is completely offScreen and not partial');
      cObj.left = 95;
      cObj.top = 95;
      cObj.setCoords();
      expect(cObj.isPartiallyOnScreen(), isFalse,
          reason: 'object is completely on screen and not partial');
      canvas.setZoom(2);
      expect(cObj.isPartiallyOnScreen(), isTrue,
          reason: 'after zooming object is partially onScreen and offScreen');
    });

    test('isPartiallyOnScreen with object inside and outside of canvas', () {
      final cObj = FabricObject({
        'left': 55,
        'top': 55,
        'width': 100,
        'height': 100,
        'strokeWidth': 0,
      });
      cObj.canvas = StaticCanvas(null, {
        'width': 120,
        'height': 120,
        'enableRetinaScaling': false,
      });
      cObj.canvas!.calcViewportBoundaries();
      expect(cObj.isPartiallyOnScreen(), isFalse,
          reason: 'object is completely onScreen');
      cObj.left = 60;
      cObj.top = 60;
      cObj.scaleX = 2;
      cObj.scaleY = 2;
      cObj.setCoords();
      expect(cObj.isPartiallyOnScreen(), isTrue,
          reason: 'object has all corners outside screen but contains canvas');
    });
  });
}
