// Port of fabric.js `src/brushes/PencilBrush.ts`.

import 'dart:math' as math;

import 'package:web/web.dart' as web;

import '../canvas/canvas.dart';
import '../event_type_defs.dart';
import '../point.dart';
import '../shadow.dart';
import '../shapes/path.dart';
import '../util/path/index.dart';
import 'base_brush.dart';
import 'typedefs.dart';

/// @private
/// @param {TSimplePathData} pathData SVG path commands
/// @returns {boolean}
bool _isEmptySVGPath(TSimplePathData pathData) {
  return joinPath(pathData) == 'M 0 0 Q 0 0 0 0 L 0 0';
}

class PencilBrush extends BaseBrush {
  /// Discard points that are less than `decimate` pixel distant from each other
  /// @type Number
  /// @default 0.4
  double decimate = 0.4;

  /// Draws a straight line between last recorded point to current pointer
  /// Used for `shift` functionality
  ///
  /// @type boolean
  /// @default false
  bool drawStraightLine = false;

  /// The event modifier key that makes the brush draw a straight line.
  /// If `null` or 'none' or any other string that is not a modifier key the feature is disabled.
  /// @type {ModifierKey | undefined | null}
  TOptionalModifierKey straightLineKey = 'shiftKey';

  List<Point> $points = <Point>[];
  bool $hasStraightLine = false;
  Point? oldEnd;

  PencilBrush(Canvas canvas) : super(canvas) {
    $points = <Point>[];
    $hasStraightLine = false;
  }

  @override
  bool needsFullRender() {
    return super.needsFullRender() || $hasStraightLine;
  }

  static Point drawSegment(
      web.CanvasRenderingContext2D ctx, Point p1, Point p2) {
    final midPoint = p1.midPointFrom(p2);
    ctx.quadraticCurveTo(p1.x, p1.y, midPoint.x, midPoint.y);
    return midPoint;
  }

  /// Invoked on mouse down
  /// @param {Point} pointer
  @override
  void onMouseDown(Point pointer, TBrushEventData ev) {
    final e = ev['e'] as web.Event;
    if (!canvas.$isMainEvent(e)) {
      return;
    }
    drawStraightLine =
        straightLineKey != null && readModifierKey(e, straightLineKey);
    $prepareForDrawing(pointer);
    // capture coordinates immediately
    // this allows to draw dots (when movement never occurs)
    $addPoint(pointer);
    $render();
  }

  /// Invoked on mouse move
  /// @param {Point} pointer
  @override
  void onMouseMove(Point pointer, TBrushEventData ev) {
    final e = ev['e'] as web.Event;
    if (!canvas.$isMainEvent(e)) {
      return;
    }
    drawStraightLine =
        straightLineKey != null && readModifierKey(e, straightLineKey);
    if (limitedToCanvasSize == true && $isOutSideCanvas(pointer)) {
      return;
    }
    if ($addPoint(pointer) && $points.length > 1) {
      if (needsFullRender()) {
        // redraw curve
        // clear top canvas
        canvas.clearContext(canvas.contextTop);
        $render();
      } else {
        final points = $points, length = points.length, ctx = canvas.contextTop;
        // draw the curve update
        $saveAndTransform(ctx);
        final oldEnd = this.oldEnd;
        if (oldEnd != null) {
          ctx.beginPath();
          ctx.moveTo(oldEnd.x, oldEnd.y);
        }
        this.oldEnd = PencilBrush.drawSegment(
          ctx,
          points[length - 2],
          points[length - 1],
        );
        ctx.stroke();
        ctx.restore();
      }
    }
  }

  /// Invoked on mouse up
  @override
  bool? onMouseUp(TBrushEventData ev) {
    final e = ev['e'] as web.Event;
    if (!canvas.$isMainEvent(e)) {
      return true;
    }
    drawStraightLine = false;
    oldEnd = null;
    $finalizeAndAddPath();

    return false;
  }

  /// @private
  /// @param {Point} pointer Actual mouse position related to the canvas.
  void $prepareForDrawing(Point pointer) {
    $reset();
    $addPoint(pointer);
    canvas.contextTop.moveTo(pointer.x, pointer.y);
  }

  /// @private
  /// @param {Point} point Point to be added to points array
  bool $addPoint(Point point) {
    if ($points.length > 1 && point.eq($points[$points.length - 1])) {
      return false;
    }
    if (drawStraightLine && $points.length > 1) {
      $hasStraightLine = true;
      $points.removeLast();
    }
    $points.add(point);
    return true;
  }

  /// Clear points array and set contextTop canvas style.
  /// @private
  void $reset() {
    $points = <Point>[];
    $setBrushStyles(canvas.contextTop);
    $setShadow();
    $hasStraightLine = false;
  }

  /// Draw a smooth path on the topCanvas using quadraticCurveTo
  /// @private
  /// @param {CanvasRenderingContext2D} [ctx]
  @override
  void $render([web.CanvasRenderingContext2D? ctx]) {
    ctx ??= canvas.contextTop;
    // JS reads `undefined` past the end of the array.
    Point? at(int i) => i < $points.length ? $points[i] : null;
    var p1 = $points[0];
    var p2 = at(1);
    $saveAndTransform(ctx);
    ctx.beginPath();
    //if we only have 2 points in the path and they are the same
    //it means that the user only clicked the canvas without moving the mouse
    //then we should be drawing a dot. A path isn't drawn between two identical dots
    //that's why we set them apart a bit
    if ($points.length == 2 && p1.x == p2!.x && p1.y == p2.y) {
      final width = this.width / 1000;
      p1.x -= width;
      p2.x += width;
    }
    ctx.moveTo(p1.x, p1.y);

    for (var i = 1; i < $points.length; i++) {
      // we pick the point between pi + 1 & pi + 2 as the
      // end point and p1 as our control point.
      PencilBrush.drawSegment(ctx, p1, p2!);
      p1 = $points[i];
      p2 = at(i + 1);
    }
    // Draw last line as a straight line while
    // we wait for the next point to be able to calculate
    // the bezier control point
    ctx.lineTo(p1.x, p1.y);
    ctx.stroke();
    ctx.restore();
  }

  /// Converts points to SVG path
  /// @param {Point[]} points Array of points
  /// @return {TSimplePathData} SVG path commands
  TSimplePathData convertPointsToSVGPath(List<Point> points) {
    final correction = width / 1000;
    return getSmoothPathFromPoints(points, correction);
  }

  /// Creates a Path object to add on canvas
  /// @param {TSimplePathData} pathData Path data
  /// @return {Path} Path to add on canvas
  Path createPath(TSimplePathData pathData) {
    final path = Path(pathData, {
      'fill': null,
      'stroke': color,
      'strokeWidth': width,
      'strokeLineCap': strokeLineCap,
      'strokeMiterLimit': strokeMiterLimit,
      'strokeLineJoin': strokeLineJoin,
      'strokeDashArray': strokeDashArray,
    });
    final shadow = this.shadow;
    if (shadow != null) {
      shadow.affectStroke = true;
      path.shadow = Shadow(shadow);
    }

    return path;
  }

  /// Decimate points array with the decimate value
  List<Point> decimatePoints(List<Point> points, double distance) {
    if (points.length <= 2) {
      return points;
    }
    var lastPoint = points[0];
    double cDistance;
    final zoom = canvas.getZoom(),
        adjustedDistance = math.pow(distance / zoom, 2),
        l = points.length - 1,
        newPoints = [lastPoint];
    // TODO investigate why this is not i < l
    for (var i = 1; i < l - 1; i++) {
      cDistance = (math.pow(lastPoint.x - points[i].x, 2) +
              math.pow(lastPoint.y - points[i].y, 2))
          .toDouble();
      if (cDistance >= adjustedDistance) {
        lastPoint = points[i];
        newPoints.add(lastPoint);
      }
    }
    // Add the last point from the original line to the end of the array.
    // This ensures decimate doesn't delete the last point on the line, and ensures the line is > 1 point.
    newPoints.add(points[l]);
    return newPoints;
  }

  /// On mouseup after drawing the path on contextTop canvas
  /// we use the points captured to create an new Path object
  /// and add it to the canvas.
  void $finalizeAndAddPath() {
    final ctx = canvas.contextTop;
    ctx.closePath();
    if (decimate != 0 && !decimate.isNaN) {
      $points = decimatePoints($points, decimate);
    }
    final pathData = convertPointsToSVGPath($points);
    if (_isEmptySVGPath(pathData)) {
      // do not create 0 width/height paths, as they are
      // rendered inconsistently across browsers
      // Firefox 4, for example, renders a dot,
      // whereas Chrome 10 renders nothing
      canvas.requestRenderAll();
      return;
    }

    final path = createPath(pathData);
    canvas.clearContext(canvas.contextTop);
    canvas.fire('before:path:created', {'path': path});
    canvas.add([path]);
    canvas.requestRenderAll();
    path.setCoords();
    $resetShadow();

    // fire event 'path' created
    canvas.fire('path:created', {'path': path});
  }
}
