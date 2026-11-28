// Port of fabric.js `src/brushes/CircleBrush.ts`.

import 'dart:js_interop';
import 'dart:math' as math;

import 'package:web/web.dart' as web;

import '../canvas/canvas.dart';
import '../color/color.dart';
import '../constants.dart';
import '../point.dart';
import '../shadow.dart';
import '../shapes/circle.dart';
import '../shapes/group.dart';
import '../shapes/object/fabric_object.dart';
import '../util/internals/get_random_int.dart' show mathRandom;
import 'base_brush.dart';
import 'typedefs.dart';

class CircleBrush extends BaseBrush {
  List<CircleBrushPoint> points = <CircleBrushPoint>[];

  CircleBrush(Canvas canvas) : super(canvas) {
    /// Width of a brush
    /// @type Number
    width = 10;
    points = <CircleBrushPoint>[];
  }

  /// Invoked inside on mouse down and mouse move
  /// @param {Point} pointer
  void drawDot(Point pointer) {
    final point = addPoint(pointer), ctx = canvas.contextTop;
    $saveAndTransform(ctx);
    dot(ctx, point);
    ctx.restore();
  }

  void dot(web.CanvasRenderingContext2D ctx, CircleBrushPoint point) {
    ctx.fillStyle = point.fill.toJS;
    ctx.beginPath();
    ctx.arc(point.x, point.y, point.radius, 0, math.pi * 2, false);
    ctx.closePath();
    ctx.fill();
  }

  /// Invoked on mouse down
  @override
  void onMouseDown(Point pointer, [TBrushEventData? ev]) {
    points = <CircleBrushPoint>[];
    canvas.clearContext(canvas.contextTop);
    $setShadow();
    drawDot(pointer);
  }

  /// Render the full state of the brush
  /// @private
  @override
  void $render() {
    final ctx = canvas.contextTop, points = this.points;
    $saveAndTransform(ctx);
    for (var i = 0; i < points.length; i++) {
      dot(ctx, points[i]);
    }
    ctx.restore();
  }

  /// Invoked on mouse move
  /// @param {Point} pointer
  @override
  void onMouseMove(Point pointer, [TBrushEventData? ev]) {
    if (limitedToCanvasSize == true && $isOutSideCanvas(pointer)) {
      return;
    }
    if (needsFullRender()) {
      canvas.clearContext(canvas.contextTop);
      addPoint(pointer);
      $render();
    } else {
      drawDot(pointer);
    }
  }

  /// Invoked on mouse up
  @override
  bool? onMouseUp([TBrushEventData? ev]) {
    final originalRenderOnAddRemove = canvas.renderOnAddRemove;
    canvas.renderOnAddRemove = false;

    final circles = <FabricObject>[];

    for (var i = 0; i < points.length; i++) {
      final point = points[i],
          circle = Circle({
            'radius': point.radius,
            'left': point.x,
            'top': point.y,
            'originX': CENTER,
            'originY': CENTER,
            'fill': point.fill,
          });

      if (shadow != null) circle.shadow = Shadow(shadow);

      circles.add(circle);
    }
    final group = Group(circles, {'canvas': canvas});

    canvas.fire('before:path:created', {'path': group});
    canvas.add([group]);
    canvas.fire('path:created', {'path': group});

    canvas.clearContext(canvas.contextTop);
    $resetShadow();
    canvas.renderOnAddRemove = originalRenderOnAddRemove;
    canvas.requestRenderAll();
    return null;
  }

  /// @param {Object} pointer
  /// @return {Point} Just added pointer point
  CircleBrushPoint addPoint(Point pointer) {
    final pointerPoint = CircleBrushPoint(
      x: pointer.x,
      y: pointer.y,
      radius: _getRandomInt(math.max(0, width - 20), width + 20) / 2,
      fill: Color(color)
          .setAlpha(_getRandomInt(0, 100) / 100)
          .toRgba(),
    );

    points.add(pointerPoint);

    return pointerPoint;
  }
}

/// TS `getRandomInt(min, max)` called with non integer bounds (JS numbers).
/// PORT NOTE: `util/internals/get_random_int.dart` only accepts `int`; this
/// local variant keeps the JS semantics (`Math.floor(Math.random() *
/// (max - min + 1)) + min`) and the same replaceable `mathRandom` source.
double _getRandomInt(num min, num max) =>
    (mathRandom() * (max - min + 1)).floorToDouble() + min;
