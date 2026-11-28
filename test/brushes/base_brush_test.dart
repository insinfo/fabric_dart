// Port of fabric.js `src/brushes/BaseBrush.spec.ts`,
// `src/brushes/CircleBrush.test.ts` and `src/brushes/SprayBrush.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/brushes/base_brush.dart';
import 'package:fabric_dart/src/brushes/circle_brush.dart';
import 'package:fabric_dart/src/brushes/pencil_brush.dart';
import 'package:fabric_dart/src/brushes/spray_brush.dart';
import 'package:fabric_dart/src/canvas/canvas.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/shapes/group.dart';
import 'package:fabric_dart/src/util/internals/get_random_int.dart';
import 'package:test/test.dart';

void main() {
  group('BaseBrush', () {
    test('initializes constructor correctly', () {
      // BaseBrush is abstract in Dart: use a concrete subclass.
      final BaseBrush brush = PencilBrush(Canvas());
      expect(brush, isA<BaseBrush>());
      expect(brush.color, 'rgb(0, 0, 0)', reason: 'default color is black');
      expect(brush.width, 1, reason: 'default width is 1');
    });

    group('canvas bounds', () {
      late Canvas canvas;

      setUp(() {
        canvas = Canvas(null, {'width': 400, 'height': 200});
      });

      tearDown(() => canvas.dispose());

      test('rejects points beyond the visible canvas when zoomed in', () {
        canvas.setZoom(2);
        final brush = PencilBrush(canvas);
        expect(brush.$isOutSideCanvas(Point(200, 100)), isFalse);
        expect(brush.$isOutSideCanvas(Point(201, 50)), isTrue);
        expect(brush.$isOutSideCanvas(Point(100, 101)), isTrue);
      });

      test('accounts for pan offsets when checking zoomed canvas boundaries',
          () {
        canvas.setViewportTransform([0.5, 0, 0, 0.5, 100, -50]);
        final brush = PencilBrush(canvas);
        expect(brush.$isOutSideCanvas(Point(-200, 100)), isFalse);
        expect(brush.$isOutSideCanvas(Point(600, 500)), isFalse);
        expect(brush.$isOutSideCanvas(Point(-201, 300)), isTrue);
        expect(brush.$isOutSideCanvas(Point(601, 300)), isTrue);
        expect(brush.$isOutSideCanvas(Point(200, 99)), isTrue);
        expect(brush.$isOutSideCanvas(Point(200, 501)), isTrue);
      });
    });
  });

  group('CircleBrush', () {
    test('can be initialized', () {
      final canvas = Canvas(null, {});
      final circleBrush = CircleBrush(canvas);
      expect(circleBrush, isA<CircleBrush>());
      expect(circleBrush.points, isEmpty);
      expect(circleBrush.width, 10);
    });
  });

  group('SprayBrush', () {
    late Canvas canvas;
    final originalRandom = mathRandom;

    setUp(() {
      canvas = Canvas();
    });

    tearDown(() {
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
