// Port of fabric.js `src/Intersection.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/intersection.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:test/test.dart';

import 'support/matchers.dart';

final polygonPoints = [
  Point(4, 1),
  Point(6, 2),
  Point(4, 5),
  Point(6, 6),
  Point(10, 3),
  Point(11, 4),
  Point(7, 9),
  Point(1, 5),
];

/// vitest `%p` of a Point.
String _p(Point p) => 'Point {"x": ${p.x}, "y": ${p.y}}';

/// TS `expect(points).toEqual([...])`.
List<Matcher> _points(List<Point> pts) =>
    [for (final p in pts) equalsPoint(p.x, p.y)];

void main() {
  group('Intersection', () {
    group('isPointInPolygon normal cases', () {
      group('testing non coincident points', () {
        final cases = <(Point, bool)>[
          (Point(0.5, 0.5), false),
          (Point(4.5, 0.5), false),
          (Point(9.5, 0.5), false),
          (Point(0.5, 2.5), false),
          (Point(4.5, 2.5), true),
          (Point(9.5, 2.5), false),
          (Point(0.5, 5.5), false),
          (Point(4.5, 5.5), true),
          (Point(8.5, 5.5), true),
          (Point(9.5, 5.5), true),
          (Point(10.5, 5.5), false),
          (Point(0.5, 8.5), false),
          (Point(4.5, 8.5), false),
          (Point(6.5, 8.5), true),
          (Point(9.5, 8.5), false),
        ];
        for (var i = 0; i < cases.length; i++) {
          final (point, result) = cases[i];
          test('${_p(point)} is in polygon $result, case index $i', () {
            expect(Intersection.isPointInPolygon(point, polygonPoints), result);
          });
        }
      });
      group('testing coincident points', () {
        final cases = <(Point, bool)>[
          (Point(4, 1), true),
          (Point(6, 2), true),
        ];
        for (var i = 0; i < cases.length; i++) {
          final (point, result) = cases[i];
          test('${_p(point)} is in polygon $result, case index $i', () {
            expect(Intersection.isPointInPolygon(point, polygonPoints), result);
          });
        }
      });
    });

    test('constructor & properties', () {
      final intersection = Intersection();

      expect(intersection, isNotNull);
      expect(intersection, isA<Intersection>());
      expect(intersection.runtimeType, Intersection);
      expect(intersection.points, <Point>[]);
      expect(intersection.status, isNull);

      const status = 'status';
      final intersectionWithStatus = Intersection(status);
      expect(intersectionWithStatus.status, status);
    });

    test('append', () {
      final point = Point(1, 1);
      final intersection = Intersection();
      final returned = intersection.append([point, point]);
      expect(returned, isA<Intersection>());
      expect(identical(returned, intersection), isTrue);
      expect(intersection.points.indexOf(point), 0);
      expect(intersection.points.length, 2);
    });

    group('isPointContained', () {
      void checkIsPointContained(Point T, Point A, Point B, bool infinite,
          bool expected, String message) {
        final actual = Intersection.isPointContained(T, A, B, infinite);
        final reversed = Intersection.isPointContained(T, B, A, infinite);

        expect(actual, expected, reason: message);
        expect(reversed, expected, reason: '$message (reversed point order)');

        if (!infinite && expected) {
          final actualInfinite = Intersection.isPointContained(T, A, B, true);
          final reversedInfinite = Intersection.isPointContained(T, B, A, true);

          expect(actualInfinite, expected, reason: '$message (infinite)');
          expect(reversedInfinite, expected,
              reason: '$message (reversed point order, infinite)');
        }
      }

      test('contained in point', () {
        checkIsPointContained(Point(10, 0), Point(10, 0), Point(10, 0), false,
            true, 'same point');
        checkIsPointContained(Point(10, 1), Point(10, 0), Point(10, 0), false,
            false, 'not same point');
        checkIsPointContained(Point(10, 1), Point(10, 0), Point(10, 0), true,
            false, 'not same point, infinite check');
      });

      test('x axis', () {
        checkIsPointContained(
            Point(5, 0), Point(5, 0), Point(10, 0), false, true, 'on edge');
        checkIsPointContained(
            Point(10, 0), Point(5, 0), Point(10, 0), false, true, 'on edge');
        checkIsPointContained(
            Point(7, 0), Point(5, 0), Point(10, 0), false, true, 'inside');
        checkIsPointContained(Point(4.9, 0), Point(5, 0), Point(10, 0), false,
            false, 'on line but not in segment');
        checkIsPointContained(Point(10.1, 0), Point(5, 0), Point(10, 0), false,
            false, 'on line but not in segment');
        checkIsPointContained(
            Point(4.9, 0), Point(5, 0), Point(10, 0), true, true, 'on line');
        checkIsPointContained(
            Point(10.1, 0), Point(5, 0), Point(10, 0), true, true, 'on line');
        checkIsPointContained(
            Point(1, 1), Point(5, 0), Point(10, 0), false, false, 'not inside');
        checkIsPointContained(
            Point(1, 1), Point(5, 0), Point(10, 0), true, false, 'not on line');
      });

      test('y axis', () {
        checkIsPointContained(
            Point(0, 5), Point(0, 5), Point(0, 10), false, true, 'on edge');
        checkIsPointContained(
            Point(0, 10), Point(0, 5), Point(0, 10), false, true, 'on edge');
        checkIsPointContained(
            Point(0, 7), Point(0, 5), Point(0, 10), false, true, 'inside');
        checkIsPointContained(Point(0, 4.9), Point(0, 5), Point(0, 10), false,
            false, 'on line but not in segment');
        checkIsPointContained(Point(0, 10.1), Point(0, 5), Point(0, 10), false,
            false, 'on line but not in segment');
        checkIsPointContained(
            Point(0, 4.9), Point(0, 5), Point(0, 10), true, true, 'on line');
        checkIsPointContained(
            Point(0, 10.1), Point(0, 5), Point(0, 10), true, true, 'on line');
        checkIsPointContained(
            Point(1, 1), Point(0, 5), Point(0, 10), false, false, 'not inside');
        checkIsPointContained(
            Point(1, 1), Point(0, 5), Point(0, 10), true, false, 'not on line');
      });

      test('sloped', () {
        checkIsPointContained(
            Point(2, 1), Point(2, 1), Point(4, 2), false, true, 'on edge');
        checkIsPointContained(
            Point(4, 2), Point(2, 1), Point(4, 2), false, true, 'on edge');
        checkIsPointContained(
            Point(3, 1.5), Point(2, 1), Point(4, 2), false, true, 'inside');
        checkIsPointContained(Point(0, 0), Point(2, 1), Point(4, 2), false,
            false, 'on line but not in segment');
        checkIsPointContained(Point(6, 3), Point(2, 1), Point(4, 2), false,
            false, 'on line but not in segment');
        checkIsPointContained(
            Point(0, 0), Point(2, 1), Point(4, 2), true, true, 'on line');
        checkIsPointContained(
            Point(6, 3), Point(2, 1), Point(4, 2), true, true, 'on line');
        checkIsPointContained(
            Point(1, 1), Point(2, 1), Point(4, 2), false, false, 'not inside');
        checkIsPointContained(
            Point(1, 1), Point(2, 1), Point(4, 2), true, false, 'not on line');
      });
    });

    group('Line Intersection Methods', () {
      test('intersectLineLine intersection', () {
        final p1 = Point(0, 0),
            p2 = Point(-10, -10),
            p3 = Point(0, 10),
            p4 = Point(10, 0),
            intersection = Intersection.intersectLineLine(p1, p2, p3, p4);
        expect(intersection, isA<Intersection>());
        expect(intersection.status, 'Intersection');
        expect(intersection.points[0], equalsPoint(5, 5));
      });

      test('intersectSegmentLine intersection', () {
        final p1 = Point(0, 0),
            p2 = Point(-10, -10),
            p3 = Point(0, 10),
            p4 = Point(10, 0),
            intersection1 = Intersection.intersectSegmentLine(p1, p2, p3, p4),
            intersection2 = Intersection.intersectSegmentLine(p4, p3, p2, p1);
        expect(intersection1, isA<Intersection>());
        expect(intersection1.status, isNull);
        expect(intersection1.points.length, 0);
        expect(intersection2, isA<Intersection>());
        expect(intersection2.status, 'Intersection');
        expect(intersection2.points.length, 1);
        expect(intersection2.points[0], equalsPoint(5, 5));
      });

      test('intersectSegmentSegment simple intersection', () {
        final p1 = Point(0, 0),
            p2 = Point(10, 10),
            p3 = Point(0, 10),
            p4 = Point(10, 0),
            intersection = Intersection.intersectSegmentSegment(p1, p2, p3, p4);
        expect(intersection, isA<Intersection>());
        expect(intersection.status, 'Intersection');
        expect(intersection.points[0], equalsPoint(5, 5));
      });

      test('intersectSegmentSegment parallel', () {
        final p1 = Point(0, 0),
            p2 = Point(0, 10),
            p3 = Point(10, 0),
            p4 = Point(10, 10),
            intersection = Intersection.intersectSegmentSegment(p1, p2, p3, p4);
        expect(intersection, isA<Intersection>());
        expect(intersection.status, 'Parallel');
        expect(intersection.points, isEmpty);
      });

      test('intersectSegmentSegment coincident', () {
        final p1 = Point(0, 0),
            p2 = Point(0, 10),
            p3 = Point(0, 0),
            p4 = Point(0, 10),
            intersection = Intersection.intersectSegmentSegment(p1, p2, p3, p4);
        expect(intersection, isA<Intersection>());
        expect(intersection.status, 'Coincident');
        expect(intersection.points, isEmpty);
      });

      test('intersectSegmentSegment coincident but different', () {
        final a = Point(0, 0),
            b = Point(0, 1),
            c = Point(0, 9),
            d = Point(0, 10);
        for (final intersection in [
          Intersection.intersectSegmentSegment(a, d, b, c),
          Intersection.intersectSegmentSegment(a, d, c, b),
          Intersection.intersectSegmentSegment(d, a, b, c),
          Intersection.intersectSegmentSegment(d, a, c, b),
          Intersection.intersectSegmentSegment(a, c, b, d),
          Intersection.intersectSegmentSegment(a, c, d, b),
          Intersection.intersectSegmentSegment(c, a, b, d),
          Intersection.intersectSegmentSegment(c, a, d, b),
        ]) {
          expect(intersection, isA<Intersection>());
          expect(intersection.status, 'Coincident');
          expect(intersection.points, isEmpty);
        }
      });

      test(
          'intersectSegmentSegment no coincident, intersectLineLine coincident',
          () {
        final p1 = Point(0, 0),
            p2 = Point(0, 10),
            p3 = Point(0, 20),
            p4 = Point(0, 15),
            segmentIntersection =
                Intersection.intersectSegmentSegment(p1, p2, p3, p4),
            segLineIntersection =
                Intersection.intersectSegmentLine(p1, p2, p3, p4),
            infiniteIntersection =
                Intersection.intersectLineLine(p1, p2, p3, p4);
        expect(segmentIntersection, isA<Intersection>());
        expect(segmentIntersection.status, isNull);
        expect(segmentIntersection.points, isEmpty);
        expect(segLineIntersection, isA<Intersection>());
        expect(segLineIntersection.status, 'Coincident');
        expect(segLineIntersection.points, isEmpty);
        expect(infiniteIntersection, isA<Intersection>());
        expect(infiniteIntersection.status, 'Coincident');
        expect(infiniteIntersection.points, isEmpty);
      });

      test('intersectSegmentSegment no intersect', () {
        final p1 = Point(0, 0),
            p2 = Point(0, 10),
            p3 = Point(10, 0),
            p4 = Point(1, 10),
            intersection = Intersection.intersectSegmentSegment(p1, p2, p3, p4);
        expect(intersection, isA<Intersection>());
        expect(intersection.status, isNull);
        expect(intersection.points, isEmpty);
      });
    });

    group('Polygon Intersection Methods', () {
      test('intersectSegmentPolygon', () {
        final p1 = Point(0, 5),
            p2 = Point(10, 5),
            p3 = Point(5, 0),
            p4 = Point(2, 10),
            p5 = Point(8, 10),
            points = [p3, p4, p5],
            intersection = Intersection.intersectSegmentPolygon(p1, p2, points);
        expect(intersection, isA<Intersection>());
        expect(intersection.status, 'Intersection');
        expect(intersection.points.length, 2);
        expect(intersection.points[0], equalsPoint(3.5, 5));
        expect(intersection.points[1], equalsPoint(6.5, 5));
      });

      test('intersectSegmentPolygon in one point', () {
        final p1 = Point(0, 5),
            p2 = Point(5, 5),
            p3 = Point(5, 0),
            p4 = Point(2, 10),
            p5 = Point(8, 10),
            points = [p3, p4, p5],
            intersection = Intersection.intersectSegmentPolygon(p1, p2, points);
        expect(intersection, isA<Intersection>());
        expect(intersection.status, 'Intersection');
        expect(intersection.points.length, 1);
        expect(intersection.points[0], equalsPoint(3.5, 5));
      });

      test('intersectSegmentPolygon no intersection', () {
        final p1 = Point(0, 5),
            p2 = Point(3, 5),
            p3 = Point(5, 0),
            p4 = Point(2, 10),
            p5 = Point(8, 10),
            points = [p3, p4, p5],
            intersection = Intersection.intersectSegmentPolygon(p1, p2, points);
        expect(intersection, isA<Intersection>());
        expect(intersection.status, isNull);
        expect(intersection.points.length, 0);
      });

      test('intersectSegmentPolygon on a polygon segment', () {
        final p1 = Point(1, 10),
            p2 = Point(9, 10),
            p3 = Point(5, 0),
            p4 = Point(2, 10),
            p5 = Point(8, 10),
            points = [p3, p4, p5],
            intersection = Intersection.intersectSegmentPolygon(p1, p2, points);
        expect(intersection, isA<Intersection>());
        expect(intersection.status, 'Coincident');
        expect(intersection.points.length, 0);
      });

      test('intersectLinePolygon one point', () {
        final p1 = Point(1, 0),
            p2 = Point(0, 0),
            p3 = Point(5, 0),
            p4 = Point(2, 10),
            p5 = Point(8, 10),
            points = [p3, p4, p5],
            intersection = Intersection.intersectLinePolygon(p1, p2, points);
        expect(intersection, isA<Intersection>());
        expect(intersection.status, 'Intersection');
        expect(intersection.points.length, 1);
        expect(intersection.points, _points([Point(5, 0)]));
      });

      test('intersectLinePolygon', () {
        final p1 = Point(0, 5),
            p2 = Point(3, 5),
            p3 = Point(5, 0),
            p4 = Point(2, 10),
            p5 = Point(8, 10),
            points = [p3, p4, p5],
            intersection = Intersection.intersectLinePolygon(p1, p2, points);
        expect(intersection, isA<Intersection>());
        expect(intersection.status, 'Intersection');
        expect(intersection.points.length, 2);
        expect(intersection.points, _points([Point(3.5, 5), Point(6.5, 5)]));
      });

      test('intersectLinePolygon on a polygon segment', () {
        final p1 = Point(1, 10),
            p2 = Point(9, 10),
            p3 = Point(5, 0),
            p4 = Point(2, 10),
            p5 = Point(8, 10),
            points = [p3, p4, p5],
            intersection = Intersection.intersectLinePolygon(p1, p2, points);
        expect(intersection, isA<Intersection>());
        expect(intersection.status, 'Coincident');
        expect(intersection.points.length, 0);
      });

      test('intersectPolygonPolygon not intersecting', () {
        final p3b = Point(50, 0),
            p4b = Point(20, 100),
            p5b = Point(80, 100),
            pointsb = [p3b, p4b, p5b],
            p3 = Point(5, 0),
            p4 = Point(2, 10),
            p5 = Point(8, 10),
            points = [p3, p4, p5],
            intersection =
                Intersection.intersectPolygonPolygon(pointsb, points);
        expect(intersection, isA<Intersection>());
        expect(intersection.status, isNull);
        expect(intersection.points.length, 0);
      });

      test('intersectPolygonPolygon intersecting', () {
        final p3b = Point(1, 1),
            p4b = Point(3, 1),
            p5b = Point(3, 3),
            p6b = Point(1, 3),
            pointsb = [p3b, p4b, p5b, p6b],
            p3 = Point(2, 2),
            p4 = Point(4, 2),
            p5 = Point(4, 4),
            p6 = Point(2, 4),
            points = [p3, p4, p5, p6],
            intersection =
                Intersection.intersectPolygonPolygon(pointsb, points);
        expect(intersection, isA<Intersection>());
        expect(intersection.status, 'Intersection');
        expect(intersection.points.length, 2);
        expect(intersection.points[0], equalsPoint(3, 2));
        expect(intersection.points[1], equalsPoint(2, 3));
      });

      test('intersectPolygonRectangle intersecting', () {
        final p3b = Point(1, 1),
            p5b = Point(3, 3),
            p3 = Point(2, 2),
            p4 = Point(4, 2),
            p5 = Point(4, 4),
            p6 = Point(2, 4),
            points = [p3, p4, p5, p6],
            intersection =
                Intersection.intersectPolygonRectangle(points, p3b, p5b);
        expect(intersection, isA<Intersection>());
        expect(intersection.status, 'Intersection');
        expect(intersection.points.length, 2);
        expect(intersection.points[0], equalsPoint(3, 2));
        expect(intersection.points[1], equalsPoint(2, 3));
      });

      test('intersectPolygonRectangle not intersecting', () {
        final p3b = Point(10, 10),
            p5b = Point(30, 30),
            p3 = Point(2, 2),
            p4 = Point(4, 2),
            p5 = Point(4, 4),
            p6 = Point(2, 4),
            points = [p3, p4, p5, p6],
            intersection =
                Intersection.intersectPolygonRectangle(points, p3b, p5b);
        expect(intersection, isA<Intersection>());
        expect(intersection.status, isNull);
        expect(intersection.points.length, 0);
      });

      test('intersectPolygonRectangle line edge case', () {
        final points = [Point(2, 2), Point(4, 2), Point(4, 4), Point(2, 4)];
        for (final [a, b] in [
          [Point(10, 3), Point(30, 3)],
          [Point(3, 10), Point(3, 30)],
        ]) {
          final intersection =
              Intersection.intersectPolygonRectangle(points, a, b);
          expect(intersection, isA<Intersection>());
          expect(intersection.status, isNull);
          expect(intersection.points.length, 0);
        }
      });

      test('intersectPolygonPolygon coincident', () {
        final points = [
          Point(0, 0),
          Point(10, 0),
          Point(15, 5),
          Point(10, 10),
          Point(-5, 5),
        ];

        var intersection =
            Intersection.intersectPolygonPolygon(points, [...points]);
        expect(intersection, isA<Intersection>());
        expect(intersection.status, 'Coincident');
        expect(intersection.points.length, 0);
        expect(intersection.points, isEmpty);

        intersection = Intersection.intersectPolygonPolygon(
            points, [...points, points[0].clone()]);
        expect(intersection.status, 'Coincident');
        expect(intersection.points.length, 0);
        expect(intersection.points, isEmpty);

        intersection = Intersection.intersectPolygonPolygon(
            points, [...points, points[points.length - 1].clone()]);
        expect(intersection.status, 'Coincident');
        expect(intersection.points.length, 0);
        expect(intersection.points, isEmpty);

        intersection = Intersection.intersectPolygonPolygon(
            points, [...points, points[1].clone()]);
        expect(intersection.status, 'Intersection');
        expect(intersection.points.length, points.length);
        expect(intersection.points, _points(points));

        intersection = Intersection.intersectPolygonPolygon(
            points, points.sublist(0, points.length - 1));
        expect(intersection.status, 'Intersection');
        expect(intersection.points.length, points.length - 1);
        expect(
            intersection.points, _points(points.sublist(0, points.length - 1)));
      });
    });
  });
}
