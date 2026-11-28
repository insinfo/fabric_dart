// Port of fabric.js `src/Point.spec.ts`.
@TestOn('browser')
library;

import 'dart:math' as math;

import 'package:fabric_dart/src/point.dart';
import 'package:test/test.dart';

/// TS `toEqual(point)` on a Point.
Matcher _equalsPoint(Point p) =>
    isA<Point>().having((e) => e.x, 'x', p.x).having((e) => e.y, 'y', p.y);

void main() {
  group('Point', () {
    test('constructor & properties', () {
      final point = Point();

      expect(point, isNotNull);
      expect(point, isA<Point>());
      expect(point.runtimeType == Point, isTrue);
      expect(point.x, 0, reason: 'constructor assign x value');
      expect(point.y, 0, reason: 'constructor assign y value');

      const x = 5, y = 6;
      final point2 = Point(x, y);
      expect(point2.x, x, reason: 'constructor pass x value');
      expect(point2.y, y, reason: 'constructor pass y value');
    });

    test('point add', () {
      const x1 = 2, y1 = 3, x2 = 4, y2 = 5;
      final point = Point(x1, y1);
      final point2 = Point(x2, y2);

      expect(point.x, x1, reason: 'constructor pass x value');
      expect(point.y, y1, reason: 'constructor pass y value');
      final returned = point.add(point2);
      expect(returned, isA<Point>(), reason: 'returns a point class');
      expect(identical(returned, point), isFalse, reason: 'is not chainable');
      expect(returned.x, x1 + x2, reason: 'x coords should be added');
      expect(returned.y, y1 + y2, reason: 'y coords should be added');
      expect(point.x, x1, reason: 'point is not changed');
      expect(point.y, y1, reason: 'point is not changed');
      expect(point2.x, x2, reason: 'point 2 is not changed');
      expect(point2.y, y2, reason: 'point 2 is not changed');
    });

    test('point addEquals', () {
      const x1 = 2, y1 = 3, x2 = 4, y2 = 5;
      final point = Point(x1, y1);
      final point2 = Point(x2, y2);

      expect(point.x, x1, reason: 'constructor pass x value');
      expect(point.y, y1, reason: 'constructor pass y value');
      final returned = point.addEquals(point2);
      expect(returned, isA<Point>(), reason: 'returns a point class');
      expect(identical(returned, point), isTrue, reason: 'is chainable');
      expect(point.x, x1 + x2, reason: 'x coords should be added');
      expect(point.y, y1 + y2, reason: 'y coords should be added');
      expect(point2.x, x2, reason: 'point 2 is not changed');
      expect(point2.y, y2, reason: 'point 2 is not changed');
    });

    test('scalarAdd', () {
      const x1 = 2, y1 = 3, scalar = 3;
      final point = Point(x1, y1);

      expect(point.x, x1, reason: 'constructor pass x value');
      expect(point.y, y1, reason: 'constructor pass y value');
      final returned = point.scalarAdd(scalar);
      expect(returned, isA<Point>(), reason: 'returns a point class');
      expect(identical(returned, point), isFalse, reason: 'is not chainable');
      expect(returned.x, x1 + scalar, reason: 'x coords should be added');
      expect(returned.y, y1 + scalar, reason: 'y coords should be added');
    });

    test('scalarAddEquals', () {
      const x1 = 2, y1 = 3, scalar = 3;
      final point = Point(x1, y1);

      expect(point.x, x1, reason: 'constructor pass x value');
      expect(point.y, y1, reason: 'constructor pass y value');
      final returned = point.scalarAddEquals(scalar);
      expect(returned, isA<Point>(), reason: 'returns a point class');
      expect(identical(returned, point), isTrue, reason: 'is chainable');
      expect(point.x, x1 + scalar, reason: 'x coords should be added');
      expect(point.y, y1 + scalar, reason: 'y coords should be added');
    });

    test('point subtract', () {
      const x1 = 2, y1 = 3, x2 = 4, y2 = 5;
      final point = Point(x1, y1);
      final point2 = Point(x2, y2);

      expect(point.x, x1, reason: 'constructor pass x value');
      expect(point.y, y1, reason: 'constructor pass y value');
      final returned = point.subtract(point2);
      expect(returned, isA<Point>(), reason: 'returns a point class');
      expect(identical(returned, point), isFalse, reason: 'is not chainable');
      expect(returned.x, x1 - x2, reason: 'x coords should be added');
      expect(returned.y, y1 - y2, reason: 'y coords should be added');
      expect(point.x, x1, reason: 'point is not changed');
      expect(point.y, y1, reason: 'point is not changed');
      expect(point2.x, x2, reason: 'point 2 is not changed');
      expect(point2.y, y2, reason: 'point 2 is not changed');
    });

    test('point subtractEquals', () {
      const x1 = 2, y1 = 3, x2 = 4, y2 = 5;
      final point = Point(x1, y1);
      final point2 = Point(x2, y2);

      expect(point.x, x1, reason: 'constructor pass x value');
      expect(point.y, y1, reason: 'constructor pass y value');
      final returned = point.subtractEquals(point2);
      expect(returned, isA<Point>(), reason: 'returns a point class');
      expect(identical(returned, point), isTrue, reason: 'is chainable');
      expect(point.x, x1 - x2, reason: 'x coords should be added');
      expect(point.y, y1 - y2, reason: 'y coords should be added');
      expect(point2.x, x2, reason: 'point 2 is not changed');
      expect(point2.y, y2, reason: 'point 2 is not changed');
    });

    test('scalarSubtract', () {
      const x1 = 2, y1 = 3, scalar = 3;
      final point = Point(x1, y1);

      expect(point.x, x1, reason: 'constructor pass x value');
      expect(point.y, y1, reason: 'constructor pass y value');
      final returned = point.scalarSubtract(scalar);
      expect(returned, isA<Point>(), reason: 'returns a point class');
      expect(identical(returned, point), isFalse, reason: 'is not chainable');
      expect(returned.x, x1 - scalar, reason: 'x coords should be added');
      expect(returned.y, y1 - scalar, reason: 'y coords should be added');
    });

    test('scalarSubtractEquals', () {
      const x1 = 2, y1 = 3, scalar = 3;
      final point = Point(x1, y1);

      expect(point.x, x1, reason: 'constructor pass x value');
      expect(point.y, y1, reason: 'constructor pass y value');
      final returned = point.scalarSubtractEquals(scalar);
      expect(returned, isA<Point>(), reason: 'returns a point class');
      expect(identical(returned, point), isTrue, reason: 'is chainable');
      expect(point.x, x1 - scalar, reason: 'x coords should be added');
      expect(point.y, y1 - scalar, reason: 'y coords should be added');
    });

    test('multiply', () {
      final a = Point(2, 3), b = Point(4, 5);

      final returned = a.multiply(b);
      expect(returned, isA<Point>(), reason: 'returns a point class');
      expect(returned.x, a.x * b.x,
          reason: 'should be the product of the x coords');
      expect(returned.y, a.y * b.y,
          reason: 'should be the product of the y coords');
    });

    test('scalarMultiply', () {
      const x1 = 2, y1 = 3, scalar = 3;
      final point = Point(x1, y1);

      expect(point.x, x1, reason: 'constructor pass x value');
      expect(point.y, y1, reason: 'constructor pass y value');
      final returned = point.scalarMultiply(scalar);
      expect(returned, isA<Point>(), reason: 'returns a point class');
      expect(identical(returned, point), isFalse, reason: 'is not chainable');
      expect(returned.x, x1 * scalar, reason: 'x coords should be added');
      expect(returned.y, y1 * scalar, reason: 'y coords should be added');
    });

    test('scalarMultiplyEquals', () {
      const x1 = 2, y1 = 3, scalar = 3;
      final point = Point(x1, y1);

      expect(point.x, x1, reason: 'constructor pass x value');
      expect(point.y, y1, reason: 'constructor pass y value');
      final returned = point.scalarMultiplyEquals(scalar);
      expect(returned, isA<Point>(), reason: 'returns a point class');
      expect(identical(returned, point), isTrue, reason: 'is chainable');
      expect(point.x, x1 * scalar, reason: 'x coords should be added');
      expect(point.y, y1 * scalar, reason: 'y coords should be added');
    });

    test('divide', () {
      final a = Point(2, 3), b = Point(4, 5);

      final returned = a.divide(b);
      expect(returned, isA<Point>(), reason: 'returns a point class');
      expect(returned.x, a.x / b.x,
          reason: 'should be the quotient of the x coords');
      expect(returned.y, a.y / b.y,
          reason: 'should be the quotient of the y coords');
    });

    test('scalarDivide', () {
      const x1 = 2, y1 = 3, scalar = 3;
      final point = Point(x1, y1);

      expect(point.x, x1, reason: 'constructor pass x value');
      expect(point.y, y1, reason: 'constructor pass y value');
      final returned = point.scalarDivide(scalar);
      expect(returned, isA<Point>(), reason: 'returns a point class');
      expect(identical(returned, point), isFalse, reason: 'is not chainable');
      expect(returned.x, x1 / scalar, reason: 'x coords should be added');
      expect(returned.y, y1 / scalar, reason: 'y coords should be added');
    });

    test('scalarDivideEquals', () {
      const x1 = 2, y1 = 3, scalar = 3;
      final point = Point(x1, y1);

      expect(point.x, x1, reason: 'constructor pass x value');
      expect(point.y, y1, reason: 'constructor pass y value');
      final returned = point.scalarDivideEquals(scalar);
      expect(returned, isA<Point>(), reason: 'returns a point class');
      expect(identical(returned, point), isTrue, reason: 'is chainable');
      expect(point.x, x1 / scalar, reason: 'x coords should be added');
      expect(point.y, y1 / scalar, reason: 'y coords should be added');
    });

    test('point eq', () {
      const x1 = 2, y1 = 3, x2 = 4, y2 = 5;
      final point = Point(x1, y1);
      final point3 = Point(x1, y1);
      final point2 = Point(x2, y2);

      expect(point.eq(point2), isFalse, reason: 'points are not equals');
      expect(point.eq(point), isTrue,
          reason: 'a point should be equal to itself');
      expect(point.eq(point3), isTrue,
          reason: 'point constructed from save var are equals');
    });

    test('point lt', () {
      const x1 = 2, y1 = 3, x2 = 4, y2 = 5;
      final point = Point(x1, y1);
      final point2 = Point(x2, y2);

      expect(point.x < point2.x, isTrue, reason: 'x1 should be less than x2');
      expect(point.y < point2.y, isTrue, reason: 'y1 should be less than y2');
      expect(point.lt(point2), isTrue,
          reason: 'point should be lt than point 2');
    });

    test('point gt', () {
      const x1 = 2, y1 = 3, x2 = 4, y2 = 5;
      final point = Point(x1, y1);
      final point2 = Point(x2, y2);

      expect(point2.x > point.x, isTrue, reason: 'x1 should be gt than x2');
      expect(point2.y > point.y, isTrue, reason: 'y1 should be gt than y2');
      expect(point2.gt(point), isTrue,
          reason: 'point2 should be gt than point');
    });

    test('point lte', () {
      const x1 = 2, y1 = 3, x2 = 4, y2 = 5;
      final point = Point(x1, y1);
      final point3 = Point(x1, y1);
      final point2 = Point(x2, y2);

      expect(point.x <= point2.x, isTrue, reason: 'x1 should be less than x2');
      expect(point.y <= point2.y, isTrue, reason: 'y1 should be less than y2');
      expect(point.lte(point2), isTrue,
          reason: 'point should be lt than point 2');
      expect(point.x <= point3.x, isTrue, reason: 'x1 should be less than x2');
      expect(point.y <= point3.y, isTrue, reason: 'y1 should be less than y2');
      expect(point.eq(point3) && point.lte(point3), isTrue,
          reason: 'lte return true on equal points');
      expect(point.lte(point), isTrue, reason: 'point is lte than itselft');
    });

    test('point gte', () {
      const x1 = 2, y1 = 3, x2 = 4, y2 = 5;
      final point = Point(x1, y1);
      final point3 = Point(x1, y1);
      final point2 = Point(x2, y2);

      expect(point2.x >= point.x, isTrue,
          reason: 'x1 should be greater than x2');
      expect(point2.y >= point.y, isTrue,
          reason: 'y1 should be greater than y2');
      expect(point2.gte(point), isTrue,
          reason: 'point2 should be gte than point');
      expect(point3.x >= point.x, isTrue,
          reason: 'x1 should be greater than x2');
      expect(point3.y >= point.y, isTrue,
          reason: 'y1 should be greater than y2');
      expect(point3.eq(point) && point3.gte(point), isTrue,
          reason: 'gte returns true on equal points');
      expect(point.gte(point), isTrue,
          reason: 'point should be gte than itself');
    });

    test('point lerp', () {
      const x1 = 2, y1 = 3, x2 = 4, y2 = 5;
      final point = Point(x1, y1);
      final point2 = Point(x2, y2);

      final returned = point.lerp(point2);
      expect(returned, isA<Point>(), reason: 'returns a point class');
      expect(identical(returned, point), isFalse, reason: 'not chainable');
      expect(returned.x, point.x + (point2.x - point.x) / 2,
          reason: 'default is in the middle');
      expect(returned.y, point.y + (point2.y - point.y) / 2,
          reason: 'default is in the middle');
      final returned2 = point.lerp(point2, 0);
      expect(returned2, _equalsPoint(point),
          reason: '0 gives you the original point');
      final returned3 = point.lerp(point2, 1);
      expect(returned3, _equalsPoint(point2),
          reason: '1 gives you the destination point');
      final returned4 = point.lerp(point2, -1);
      expect(returned4, _equalsPoint(point),
          reason: '-1 < 0 so t = 0 gives you the original point');
      final returned5 = point.lerp(point2, 2);
      expect(returned5, _equalsPoint(point2),
          reason: '2 > 1 so t = 1 gives you the destination point');
    });

    test('point distance from', () {
      const x1 = 2, y1 = 3, x2 = 4, y2 = 5;
      final point = Point(x1, y1);
      final point2 = Point(x2, y2);

      final returned = point.distanceFrom(point2);
      expect(returned, isA<num>(), reason: 'returns a number');
      expect(
          returned,
          math.sqrt(math.pow(point2.x - point.x, 2) +
              math.pow(point2.y - point.y, 2)),
          reason: 'return the geometric distance between coords');
    });

    test('midPointFrom', () {
      const x1 = 2, y1 = 3, x2 = 4, y2 = 5;
      final point = Point(x1, y1);
      final point2 = Point(x2, y2);

      final returned = point.midPointFrom(point2);
      expect(returned, isA<Point>(), reason: 'returns a point class');
      expect(identical(returned, point), isFalse, reason: 'not chainable');
      expect(returned.x, point.x + (point2.x - point.x) / 2,
          reason: 'point.x is in the middle');
      expect(returned.y, point.y + (point2.y - point.y) / 2,
          reason: 'point.y is in the middle');
    });

    test('min', () {
      const x1 = 2, y1 = 3, x2 = 4, y2 = 1;
      final point = Point(x1, y1);
      final point2 = Point(x2, y2);

      final returned = point.min(point2);
      expect(returned, isA<Point>(), reason: 'returns a point class');
      expect(identical(returned, point), isFalse, reason: 'not chainable');
      expect(returned.x, math.min(point.x, point2.x),
          reason: 'point.x is the min from the points');
      expect(returned.y, math.min(point.y, point2.y),
          reason: 'point.y is the min from the points');
    });

    test('max', () {
      const x1 = 2, y1 = 3, x2 = 4, y2 = 1;
      final point = Point(x1, y1);
      final point2 = Point(x2, y2);

      final returned = point.max(point2);
      expect(returned, isA<Point>(), reason: 'returns a point class');
      expect(identical(returned, point), isFalse, reason: 'not chainable');
      expect(returned.x, math.max(point.x, point2.x),
          reason: 'point.x is the max from the points');
      expect(returned.y, math.max(point.y, point2.y),
          reason: 'point.y is the max from the points');
    });

    test('toString', () {
      const x1 = 2, y1 = 3;
      final point = Point(x1, y1);

      final returned = point.toString();
      expect(returned, isA<String>(), reason: 'returns a string');
      // JS: `point.x + ',' + point.y` → '2,3'.
      expect(returned, '2,3', reason: 'coords concat with ,');
      // Extra (port): JS number formatting of non-integers.
      expect(Point(1.5, -0.25).toString(), '1.5,-0.25');
    });

    test('setXY', () {
      const x1 = 2, y1 = 3, x2 = 4, y2 = 8;
      final point = Point(x1, y1);

      final returned = point.setXY(x2, y2);
      expect(returned, isA<Point>(), reason: 'returns a point class');
      expect(identical(returned, point), isTrue, reason: 'chainable');
      expect(returned.x, x2, reason: 'it changed x property');
      expect(returned.y, y2, reason: 'it changed x property');
    });

    test('setX', () {
      const x1 = 2, y1 = 3, x2 = 4;
      final point = Point(x1, y1);

      final returned = point.setX(x2);
      expect(returned, isA<Point>(), reason: 'returns a point class');
      expect(identical(returned, point), isTrue, reason: 'chainable');
      expect(returned.x, x2, reason: 'it changed x property');
    });

    test('setY', () {
      const x1 = 2, y1 = 3, y2 = 8;
      final point = Point(x1, y1);

      final returned = point.setY(y2);
      expect(returned, isA<Point>(), reason: 'returns a point class');
      expect(identical(returned, point), isTrue, reason: 'chainable');
      expect(returned.y, y2, reason: 'it changed y property');
    });

    test('setFromPoint', () {
      const x1 = 2, y1 = 3, x2 = 4, y2 = 8;
      final point = Point(x1, y1);
      final point2 = Point(x2, y2);

      final returned = point.setFromPoint(point2);
      expect(returned, isA<Point>(), reason: 'returns a point class');
      expect(identical(returned, point), isTrue, reason: 'chainable');
      expect(returned.x, point2.x, reason: 'it changed x property');
      expect(returned.y, point2.y, reason: 'it changed x property');
    });

    test('swap', () {
      const x1 = 2, y1 = 3, x2 = 4, y2 = 8;
      final point = Point(x1, y1);
      final point2 = Point(x2, y2);

      // `swap` returns void in Dart (TS: returns undefined).
      point.swap(point2);
      expect(point.x, x2, reason: 'swapped x');
      expect(point.y, y2, reason: 'swapped y');
      expect(point2.x, x1, reason: 'swapped x');
      expect(point2.y, y1, reason: 'swapped y');
    });

    test('clone', () {
      const x1 = 2, y1 = 3;
      final point = Point(x1, y1);

      final returned = point.clone();
      expect(returned, isA<Point>(), reason: 'returns a point class');
      expect(identical(returned, point), isFalse, reason: 'is not chainable');
      expect(returned.x, point.x, reason: 'x coords should be same');
      expect(returned.y, point.y, reason: 'y coords should be same');
    });

    test('rotate', () {
      final point = Point(5, 1);
      final rotated = point.rotate(math.pi);
      expect(rotated.x, -5, reason: 'rotated x');
      expect(rotated.y, -1, reason: 'rotated y');
    });

    test('rotate with origin point', () {
      final point = Point(5, 1);
      final rotated = point.rotate(math.pi, Point(4, 1));
      expect(rotated.x, 3, reason: 'rotated x around 4');
      expect(rotated.y, 1, reason: 'rotated y around 1');
    });

    // Extra (port phase) cases kept from the previous partial port.
    test('fromXY copies', () {
      final point = Point(10, 20);
      final fromXY = Point.fromXY(point);
      expect(fromXY.x, 10);
      expect(fromXY.y, 20);
      expect(identical(fromXY, point), isFalse);
    });

    test('transform', () {
      final p = Point(2, 2).transform([3, 0, 0, 2, 10, 4]);
      expect(p.x, 16);
      expect(p.y, 8);
      final p2 = Point(2, 2).transform([3, 0, 0, 2, 10, 4], true);
      expect(p2.x, 6);
      expect(p2.y, 4);
    });
  });
}
