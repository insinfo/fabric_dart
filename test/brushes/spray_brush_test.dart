// Port of fabric.js `src/brushes/SprayBrush.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/brushes/spray_brush.dart';
import 'package:fabric_dart/src/canvas/canvas.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/shapes/group.dart';
import 'package:fabric_dart/src/util/internals/get_random_int.dart';
import 'package:test/test.dart';

void main() {
  group('SprayBrush', () {
    late Canvas canvas;
    final originalRandom = mathRandom;

    setUp(() {
      canvas = Canvas();
    });

    tearDown(() {
      // vi.spyOn(Math, 'random') -> swap the overridable `mathRandom` hook.
      mathRandom = originalRandom;
      return canvas.dispose();
    });

    test(
        'preserves differently sized dots at the same center while removing duplicates',
        () {
      final brush = SprayBrush(canvas);
      brush.width = 0;
      brush.density = 1;
      brush.dotWidth = 4;
      brush.dotWidthVariance = 3;

      var random = 0.0;
      mathRandom = () => random;
      brush.onMouseDown(Point(20, 30));
      random = 0.25;
      brush.onMouseMove(Point(40, 50));
      random = 0.99;
      brush.onMouseMove(Point(17, 27));
      brush.onMouseMove(Point(17, 27));
      brush.onMouseUp();

      final group = canvas.item(0) as Group;
      expect(
        group.getObjects().map((rect) {
          final c = rect.getCenterPoint();
          return [c.x, c.y, rect.width, rect.height];
        }).toList(),
        equals([
          [20.5, 30.5, 1, 1],
          [41, 51, 2, 2],
          [20.5, 30.5, 7, 7],
        ]),
      );
    });
  });
}
