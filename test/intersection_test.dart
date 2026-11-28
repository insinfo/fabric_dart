// Port of fabric.js `src/Intersection.spec.ts` (main cases).
@TestOn('browser')
library;

import 'package:fabric_dart/src/intersection.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:test/test.dart';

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

void main() {
  group('Intersection', () {
    group('isPointInPolygon', () {
      final cases = <List<Object>>[
        [Point(0.5, 0.5), false],
        [Point(4.5, 0.5), false],
        [Point(9.5, 0.5), false],
        [Point(0.5, 2.5), false],
        [Point(4.5, 2.5), true],
        [Point(9.5, 2.5), false],
        [Point(0.5, 5.5), false],
        [Point(4.5, 5.5), true],
        [Point(8.5, 5.5), true],
        [Point(9.5, 5.5), true],
        [Point(10.5, 5.5), false],
        [Point(0.5, 8.5), false],
        [Point(4.5, 8.5), false],
        [Point(6.5, 8.5), true],
        [Point(9.5, 8.5), false],
        // coincident
        [Point(4, 1), true],
        [Point(6, 2), true],
      ];
      for (var i = 0; i < cases.length; i++) {
        test('case $i', () {
          expect(
            Intersection.isPointInPolygon(cases[i][0] as Point, polygonPoints),
            cases[i][1],
          );
        });
      }
    });

    test('constructor & properties', () {
      final intersection = Intersection();
      expect(intersection.points, isEmpty);
      expect(intersection.status, isNull);
      expect(Intersection('status').status, 'status');
    });

    test('append', () {
      final point = Point(1, 1);
      final intersection = Intersection();
      final returned = intersection.append([point, point]);
      expect(identical(returned, intersection), isTrue);
      expect(intersection.points.indexOf(point), 0);
      expect(intersection.points.length, 2);
    });

    test('isPointContained', () {
      expect(
          Intersection.isPointContained(
              Point(10, 0), Point(10, 0), Point(10, 0)),
          isTrue);
      expect(
          Intersection.isPointContained(
              Point(10, 1), Point(10, 0), Point(10, 0)),
          isFalse);
      // vertical segment
      expect(
          Intersection.isPointContained(
              Point(0, 5), Point(0, 0), Point(0, 10)),
          isTrue);
      expect(
          Intersection.isPointContained(
              Point(0, 15), Point(0, 0), Point(0, 10)),
          isFalse);
      expect(
          Intersection.isPointContained(
              Point(0, 15), Point(0, 0), Point(0, 10), true),
          isTrue);
      // sloped
      expect(
          Intersection.isPointContained(
              Point(5, 5), Point(0, 0), Point(10, 10)),
          isTrue);
      expect(
          Intersection.isPointContained(
              Point(15, 15), Point(0, 0), Point(10, 10)),
          isFalse);
      expect(
          Intersection.isPointContained(
              Point(-15, -15), Point(0, 0), Point(10, 10), true),
          isTrue);
    });

    test('intersectLineLine', () {
      final p1 = Point(0, 0), p2 = Point(2, 2);
      final p3 = Point(0, 10), p4 = Point(10, 0);
      final inter = Intersection.intersectLineLine(p1, p2, p3, p4);
      expect(inter.status, 'Intersection');
      expect(inter.points.length, 1);
      expect(inter.points[0].x, 5);
      expect(inter.points[0].y, 5);
      expect(
          Intersection.intersectSegmentSegment(p1, Point(10, 10), p3, p4)
              .points[0]
              .eq(Point(5, 5)),
          isTrue);
      final segment = Intersection.intersectSegmentSegment(p1, p2, p3, p4);
      expect(segment.status, isNull);
      expect(segment.points, isEmpty);
      final segLine = Intersection.intersectSegmentLine(p1, p2, p3, p4);
      expect(segLine.status, isNull);
      final parallel = Intersection.intersectLineLine(
          Point(0, 0), Point(0, 10), Point(10, 0), Point(10, 10));
      expect(parallel.status, 'Parallel');
      final coincident = Intersection.intersectLineLine(
          Point(0, 0), Point(0, 10), Point(0, 20), Point(0, 30));
      expect(coincident.status, 'Coincident');
      final notCoincident = Intersection.intersectSegmentSegment(
          Point(0, 0), Point(0, 10), Point(0, 20), Point(0, 30));
      expect(notCoincident.status, isNull);
    });

    test('intersectSegmentPolygon / intersectPolygonPolygon', () {
      final points = [Point(0, 0), Point(10, 0), Point(10, 10), Point(0, 10)];
      final inter = Intersection.intersectSegmentPolygon(
          Point(-5, 5), Point(5, 5), points);
      expect(inter.status, 'Intersection');
      expect(inter.points.length, 1);
      expect(inter.points[0].eq(Point(0, 5)), isTrue);
      final line = Intersection.intersectLinePolygon(
          Point(-5, 5), Point(5, 5), points);
      expect(line.points.length, 2);

      final pp = Intersection.intersectPolygonPolygon(
          points, [Point(5, 5), Point(15, 5), Point(15, 15), Point(5, 15)]);
      expect(pp.status, 'Intersection');
      expect(pp.points.length, 2);
      final same = Intersection.intersectPolygonPolygon(points, points);
      expect(same.status, 'Coincident');

      final rect = Intersection.intersectPolygonRectangle(
          points, Point(15, 15), Point(5, 5));
      expect(rect.status, 'Intersection');
      expect(rect.points.length, 2);
    });
  });
}
