// Port of fabric.js `src/Point.spec.ts` (main cases).
@TestOn('browser')
library;

import 'dart:math' as math;

import 'package:fabric_dart/src/point.dart';
import 'package:test/test.dart';

void main() {
  group('Point', () {
    test('constructor & properties', () {
      final point = Point(10, 20);
      expect(point.x, 10);
      expect(point.y, 20);
      final p0 = Point();
      expect(p0.x, 0);
      expect(p0.y, 0);
      final fromXY = Point.fromXY(point);
      expect(fromXY.x, 10);
      expect(fromXY.y, 20);
      expect(identical(fromXY, point), isFalse);
    });

    test('add / addEquals', () {
      final point = Point(-2, 3), point2 = Point(10, -20);
      final returned = point.add(point2);
      expect(identical(returned, point), isFalse);
      expect(returned.x, 8);
      expect(returned.y, -17);
      expect(point.x, -2);
      final r2 = point.addEquals(point2);
      expect(identical(r2, point), isTrue);
      expect(point.x, 8);
      expect(point.y, -17);
    });

    test('scalarAdd / scalarAddEquals', () {
      final point = Point(-2, 3);
      final returned = point.scalarAdd(5);
      expect(returned.x, 3);
      expect(returned.y, 8);
      point.scalarAddEquals(5);
      expect(point.x, 3);
      expect(point.y, 8);
    });

    test('subtract / subtractEquals / scalarSubtract', () {
      final point = Point(-2, 3), point2 = Point(10, -20);
      final returned = point.subtract(point2);
      expect(returned.x, -12);
      expect(returned.y, 23);
      point.subtractEquals(point2);
      expect(point.x, -12);
      expect(point.y, 23);
      final s = Point(-2, 3).scalarSubtract(5);
      expect(s.x, -7);
      expect(s.y, -2);
      final s2 = Point(-2, 3)..scalarSubtractEquals(5);
      expect(s2.x, -7);
      expect(s2.y, -2);
    });

    test('multiply / divide', () {
      final point = Point(-2, 3), point2 = Point(10, -20);
      final m = point.multiply(point2);
      expect(m.x, -20);
      expect(m.y, -60);
      final sm = point.scalarMultiply(3);
      expect(sm.x, -6);
      expect(sm.y, 9);
      final d = Point(20, 30).divide(Point(10, 3));
      expect(d.x, 2);
      expect(d.y, 10);
      final sd = Point(20, 30).scalarDivide(10);
      expect(sd.x, 2);
      expect(sd.y, 3);
      final sde = Point(20, 30)..scalarDivideEquals(10);
      expect(sde.x, 2);
      final sme = Point(2, 3)..scalarMultiplyEquals(2);
      expect(sme.y, 6);
    });

    test('comparisons', () {
      final point = Point(-2, 3), point2 = Point(-2, 3), point3 = Point(10, 10);
      expect(point.eq(point2), isTrue);
      expect(point.eq(point3), isFalse);
      expect(point.lt(point3), isTrue);
      expect(point3.lt(point), isFalse);
      expect(point.lte(point2), isTrue);
      expect(point3.gt(point), isTrue);
      expect(point.gte(point2), isTrue);
      expect(point.gt(point2), isFalse);
    });

    test('lerp / midPointFrom', () {
      final point = Point(1, 2), point2 = Point(5, 6);
      final l = point.lerp(point2);
      expect(l.x, 3);
      expect(l.y, 4);
      final l2 = point.lerp(point2, 0.25);
      expect(l2.x, 2);
      expect(l2.y, 3);
      final l3 = point.lerp(point2, 2);
      expect(l3.x, 5);
      expect(l3.y, 6);
      final l4 = point.lerp(point2, -1);
      expect(l4.x, 1);
      final mid = point.midPointFrom(point2);
      expect(mid.x, 3);
      expect(mid.y, 4);
    });

    test('distanceFrom / min / max', () {
      final point = Point(-2, -3), point2 = Point(1, 1);
      expect(point.distanceFrom(point2), 5);
      final mn = Point(1, 10).min(Point(5, 2));
      expect(mn.x, 1);
      expect(mn.y, 2);
      final mx = Point(1, 10).max(Point(5, 2));
      expect(mx.x, 5);
      expect(mx.y, 10);
    });

    test('toString', () {
      expect(Point(10, 20).toString(), '10,20');
      expect(Point(1.5, -0.25).toString(), '1.5,-0.25');
    });

    test('setters, swap and clone', () {
      final point = Point(2, 3);
      expect(identical(point.setXY(-1, -5), point), isTrue);
      expect(point.x, -1);
      expect(point.y, -5);
      point.setX(7);
      point.setY(8);
      expect(point.x, 7);
      expect(point.y, 8);
      point.setFromPoint(Point(1, 2));
      expect(point.x, 1);
      expect(point.y, 2);
      final other = Point(10, 20);
      point.swap(other);
      expect(point.x, 10);
      expect(point.y, 20);
      expect(other.x, 1);
      expect(other.y, 2);
      final clone = point.clone();
      expect(identical(clone, point), isFalse);
      expect(clone.eq(point), isTrue);
    });

    test('rotate', () {
      final rotated = Point().rotate(math.pi / 2, Point(100, 200));
      expect(rotated.x, 300);
      expect(rotated.y, 100);
      final r2 = Point(1, 0).rotate(math.pi);
      expect(r2.x, -1);
      expect(r2.y, 0);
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
