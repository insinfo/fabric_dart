// Port of fabric.js `src/controls/scale.test.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/canvas/canvas.dart';
import 'package:fabric_dart/src/controls/scale.dart';
import 'package:fabric_dart/src/event_type_defs.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/shapes/rect.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

//
// prep for tests
//
({web.MouseEvent moveEvent, Transform transform, Point pointer, Rect target})
    createZeroThickRectangleScalingItems(
  Map<String, dynamic> rectOptions,
  String usedCorner,
  Point pointDiff,
) {
  const extraMargin = 100;
  final width = rectOptions['width'] as num,
      height = rectOptions['height'] as num;

  // create canvas as large as the rect + margin
  final canvas = Canvas('canvas', {
    'width': width + extraMargin,
    'height': height + extraMargin,
  });

  // create rect in the center of rect
  final target = Rect({
    'strokeWidth': 0,
    'stroke': 'black',
    ...rectOptions,
    'left': (width + extraMargin) / 2,
    'top': (height + extraMargin) / 2,
    'originX': 'center',
    'originY': 'center',
  });

  // add rect to canvas or we get undefined issues
  canvas.add([target]);

  // create mouse event near center of rect, as the 0 size will put it on the middle scaler
  final canvasOffset = canvas.calcOffset();

  final mouseDown = web.MouseEvent(
    'mousedown',
    web.MouseEventInit(
      clientX: (canvasOffset.left + target.oCoords[usedCorner]!.x).toInt(),
      clientY: (canvasOffset.top + target.oCoords[usedCorner]!.y).toInt(),
    ),
  );

  final moveEvent = web.MouseEvent(
    'mousemove',
    web.MouseEventInit(
      clientX: (canvasOffset.left + target.oCoords[usedCorner]!.x + pointDiff.x)
          .toInt(),
      clientY: (canvasOffset.top + target.oCoords[usedCorner]!.y + pointDiff.y)
          .toInt(),
    ),
  );

  canvas.setActiveObject(target);
  target.$$corner = usedCorner;
  canvas.$setupCurrentTransform(mouseDown, target, false);
  final transform = canvas.$currentTransform!;
  final pointer = canvas.getScenePoint(moveEvent);

  // return items used by our action handler
  return (
    moveEvent: moveEvent,
    transform: transform,
    pointer: pointer,
    target: target
  );
}

//
// actual tests
//
void main() {
  group('Scale', () {
    test(
        'adjusts a 0 width rect for polyActionhandler without it returning Infinity/NaN side scale',
        () {
      // when NaN wasn't handled correctly, the polygon would disappear. Now, it stays
      final items = createZeroThickRectangleScalingItems(
        {'width': 0, 'height': 60},
        'mr',
        Point(20, 0), // moving right
      );
      final transform = items.transform, pointer = items.pointer;
      final currentScale = items.target.scaleX;
      final didScale =
          scalingX(items.moveEvent, transform, pointer.x, pointer.y);
      expect(currentScale, transform.target.scaleX);
      expect(transform.target.scaleX.isNaN, isFalse);
      expect(transform.target.scaleX, isNot(double.infinity));
      expect(didScale, isFalse);
    });

    test(
        'adjusts a 0 width rect for polyActionhandler without it returning Infinity/NaN corner scale',
        () {
      // when NaN wasn't handled correctly, the polygon would disappear. Now, it stays
      final items = createZeroThickRectangleScalingItems(
        {'width': 0, 'height': 60},
        'br',
        Point(20, 20), // moving right
      );
      final transform = items.transform, pointer = items.pointer;
      final currentScaleX = items.target.scaleX;
      final currentScaleY = items.target.scaleY;
      final didScale =
          scalingX(items.moveEvent, transform, pointer.x, pointer.y);
      expect(currentScaleX, transform.target.scaleX);
      expect(currentScaleY, transform.target.scaleY);
      expect(transform.target.scaleX.isNaN, isFalse);
      expect(transform.target.scaleX, isNot(double.infinity));
      expect(didScale, isFalse);
    });

    test(
        'adjusts a 0 height rect for polyActionhandler without it returning Infinity/NaN side scale',
        () {
      // when NaN wasn't handled correctly, the polygon would disappear. Now, it stays
      final items = createZeroThickRectangleScalingItems(
        {'width': 60, 'height': 0},
        'mb',
        Point(0, 20),
      );
      final transform = items.transform, pointer = items.pointer;

      final didScale =
          scalingY(items.moveEvent, transform, pointer.x, pointer.y);

      expect(transform.target.scaleY.isNaN, isFalse);
      expect(transform.target.scaleY, isNot(double.infinity));
      expect(didScale, isFalse);
    });

    test(
        'adjusts a 0 height rect for polyActionhandler without it returning Infinity/NaN corner scale',
        () {
      // when NaN wasn't handled correctly, the polygon would disappear. Now, it stays
      final items = createZeroThickRectangleScalingItems(
        {'width': 60, 'height': 0},
        'br',
        Point(20, 20),
      );
      final transform = items.transform, pointer = items.pointer;

      final didScale =
          scalingY(items.moveEvent, transform, pointer.x, pointer.y);

      expect(transform.target.scaleY.isNaN, isFalse);
      expect(transform.target.scaleY, isNot(double.infinity));
      expect(didScale, isFalse);
    });
  });
}
