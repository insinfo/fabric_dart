// Port of fabric.js `packages/aligning-guidelines/src/util/basic.spec.ts`.
@TestOn('browser')
library;

import 'dart:math' as math;

import 'package:fabric_dart/src/extensions/aligning_guidelines/util/basic.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/shapes/rect.dart';
import 'package:test/test.dart';

/// TS `toEqual` on points (`Point` has no `==` in the port).
Map<String, double> _xy(Point p) => {'x': p.x, 'y': p.y};
List<Map<String, double>> _xys(List<Point> l) => l.map(_xy).toList();

final math.Random _random = math.Random();

int rnd(int start, [int? end]) {
  if (end == null) {
    end = start;
    start = 0;
  }
  return (_random.nextDouble() * (end - start)).floor() +
      start; // NOSONAR: test data.
}

void main() {
  group('getDistance', () {
    test('returns the distance between the 2 numbers', () {
      expect(getDistance(4, 6), 2);
      expect(getDistance(6, 4), 2);
      expect(getDistance(-6, -4), 2);
      expect(getDistance(6, -4), 10);
    });
  });

  group('getDistanceList', () {
    test('returns the distance list', () {
      // getDistanceList point: Point, list: Point[], type: 'x' | 'y'
      final point = Point(0, 0);
      final list = [
        Point(2, 3),
        Point(-2, -3),
        Point(3, 3),
        Point(4, 4),
      ];
      final xList = getDistanceList(point, list, 'x');
      expect(xList.dis, 2);
      expect(_xys(xList.arr), _xys([list[0], list[1]]));

      final yList = getDistanceList(point, list, 'y');
      expect(yList.dis, 3);
      expect(_xys(yList.arr), _xys(list.sublist(0, 3)));
    });
  });

  group('getPointMap', () {
    test('returns the pointMap', () {
      final target = Rect({
        'left': rnd(-100, 100),
        'top': rnd(-100, 100),
        'width': rnd(100),
        'height': rnd(100),
      });
      final coords = target.getCoords();
      final pointMap = getPointMap(target);
      expect(
        _xys([
          pointMap['tl']!,
          pointMap['tr']!,
          pointMap['br']!,
          pointMap['bl']!
        ]),
        _xys(coords),
      );
      final arr = <Point>[];
      final p = [...coords, coords[0]];
      for (var i = 0; i < coords.length; i++) {
        arr.add(p[i].add(p[i + 1]).scalarDivide(2));
      }
      expect(
        _xys([
          pointMap['mt']!,
          pointMap['mr']!,
          pointMap['mb']!,
          pointMap['ml']!
        ]),
        _xys(arr),
      );
    });
  });

  group('getContraryMap', () {
    test('returns the contraryMap', () {
      final target = Rect({
        'left': rnd(-100, 100),
        'top': rnd(-100, 100),
        'width': rnd(100),
        'height': rnd(100),
      });
      final aCoords = target.calcACoords();
      final pointMap = getContraryMap(target);
      final tl = pointMap['tl']!,
          tr = pointMap['tr']!,
          br = pointMap['br']!,
          bl = pointMap['bl']!,
          mt = pointMap['mt']!,
          mr = pointMap['mr']!,
          ml = pointMap['ml']!,
          mb = pointMap['mb']!;
      expect(_xy(tl), _xy(aCoords.br));
      expect(_xy(tr), _xy(aCoords.bl));
      expect(_xy(br), _xy(aCoords.tl));
      expect(_xy(bl), _xy(aCoords.tr));
      expect(_xy(mt), _xy(aCoords.br.add(aCoords.bl).scalarDivide(2)));
      expect(_xy(mr), _xy(aCoords.bl.add(aCoords.tl).scalarDivide(2)));
      expect(_xy(mb), _xy(aCoords.tl.add(aCoords.tr).scalarDivide(2)));
      expect(_xy(ml), _xy(aCoords.tr.add(aCoords.br).scalarDivide(2)));
    });
  });
}
