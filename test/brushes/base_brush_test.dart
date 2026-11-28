// Port of fabric.js `src/brushes/BaseBrush.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/brushes/base_brush.dart';
import 'package:fabric_dart/src/brushes/pencil_brush.dart';
import 'package:fabric_dart/src/brushes/typedefs.dart';
import 'package:fabric_dart/src/canvas/canvas.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:test/test.dart';

/// PORT NOTE: `BaseBrush` is abstract in Dart (the TS test instantiates the
/// abstract class through a `@ts-expect-error`); a no-op subclass stands in.
class _TestBrush extends BaseBrush {
  _TestBrush(super.canvas);
  @override
  void $render() {}
  @override
  void onMouseDown(Point pointer, TBrushEventData ev) {}
  @override
  void onMouseMove(Point pointer, TBrushEventData ev) {}
  @override
  bool? onMouseUp(TBrushEventData ev) => null;
}

void main() {
  group('BaseBrush', () {
    test('initializes constructor correctly', () {
      final canvas = Canvas();
      final BaseBrush brush = _TestBrush(canvas);
      expect(brush, isA<BaseBrush>(),
          reason: 'should inherit from fabric.BaseBrush');
      expect(brush.color, 'rgb(0, 0, 0)', reason: 'default color is black');
      expect(brush.width, 1, reason: 'default width is 1');
      canvas.dispose();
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
}
