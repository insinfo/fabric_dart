// Port of fabric.js `packages/cropping-controls/src/controlRendering.ts`.
//
// PORT NOTE: TS functions declared with `this: Control` take the control as
// explicit first parameter ([ControlRendererWithThis] for the renderers, bound
// by `Control` when passed as `render` option).

import 'package:web/web.dart' as web;

import '../../canvas/canvas.dart';
import '../../controls/control.dart';
import '../../controls/control_rendering.dart';
import '../../intersection.dart';
import '../../point.dart';
import '../../shapes/object/fabric_object.dart';
import '../../typedefs.dart';
import '../../util/misc/matrix.dart';
import '../../util/misc/radians_degrees_conversion.dart';

/// JS `a || b` for numbers (0 and NaN are falsy).
double _jsOr(double a, double b) => (a == 0 || a.isNaN) ? b : a;

/// Custom shouldActivate for L-shaped corner controls.
/// Checks if pointer is within either arm of the L.
///
/// PORT NOTE: TS `this: Control` is the explicit first parameter.
bool shouldActivateCorner(
  Control control,
  String controlKey,
  FabricObject fabricObject,
  Point pointer,
  TCornerPoint corner,
) {
  final canvas = fabricObject.canvas;
  if (!(canvas is Canvas &&
          identical(canvas.getActiveObject(), fabricObject)) ||
      !fabricObject.isControlVisible(controlKey)) {
    return false;
  }

  final tl = corner.tl, tr = corner.tr, br = corner.br, bl = corner.bl;
  final center = Point(
    (tl.x + tr.x + br.x + bl.x) / 4,
    (tl.y + tr.y + br.y + bl.y) / 4,
  );

  final sizeX = _jsOr(control.sizeX, fabricObject.cornerSize);
  final sizeY = _jsOr(control.sizeY, fabricObject.cornerSize);
  final length = sizeX;
  final thickness = sizeY;
  final halfT = thickness / 2;

  final objectAngle = _jsOr(fabricObject.angle, 0);
  final totalAngle = objectAngle + _jsOr(control.angle, 0);
  final t = multiplyTransformMatrixArray([
    createTranslateMatrix(center.x, center.y),
    createRotateMatrix(TComposeMatrixArgs(angle: totalAngle)),
  ]);

  final hArm = [
    Point(-halfT, -halfT).transform(t),
    Point(length + halfT, -halfT).transform(t),
    Point(length + halfT, halfT).transform(t),
    Point(-halfT, halfT).transform(t),
  ];

  final vArm = [
    Point(-halfT, -halfT).transform(t),
    Point(halfT, -halfT).transform(t),
    Point(halfT, length + halfT).transform(t),
    Point(-halfT, length + halfT).transform(t),
  ];

  return Intersection.isPointInPolygon(pointer, hArm) ||
      Intersection.isPointInPolygon(pointer, vArm);
}

/// Render a rounded segment control (line with round caps).
/// Useful for edge resize handles.
/// @param {CanvasRenderingContext2D} ctx context to render on
/// @param {Number} left x coordinate where the control center should be
/// @param {Number} top y coordinate where the control center should be
/// @param {Object} styleOverride override for FabricObject controls style
/// @param {FabricObject} fabricObject the fabric object for which we are rendering controls
void renderRoundedSegmentControl(
  Control control,
  web.CanvasRenderingContext2D ctx,
  double left,
  double top,
  ControlRenderingStyleOverride styleOverride,
  FabricObject fabricObject,
) {
  ctx.save();
  final props =
      control.commonRenderProps(ctx, left, top, fabricObject, styleOverride);
  final stroke = props.stroke, xSize = props.xSize, ySize = props.ySize;
  final length = xSize > ySize ? xSize : ySize,
      thickness = xSize < ySize ? xSize : ySize,
      halfLength = length / 2,
      strokeWidth = fabricObject.borderScaleFactor * 2;

  ctx.rotate(degreesToRadians(control.angle));
  ctx.lineCap = 'round';
  ctx.beginPath();
  ctx.moveTo(-halfLength, 0);
  ctx.lineTo(halfLength, 0);

  if (stroke) {
    ctx.lineWidth = thickness;
    ctx.stroke();
  }

  ctx.strokeStyle = ctx.fillStyle;
  ctx.lineWidth = stroke ? thickness - strokeWidth : thickness;
  ctx.stroke();
  ctx.restore();
}

/// Render an L-shaped corner control using two rounded segments.
/// Matches the style of renderRoundedSegmentControl.
void renderCornerControl(
  Control control,
  web.CanvasRenderingContext2D ctx,
  double left,
  double top,
  ControlRenderingStyleOverride styleOverride,
  FabricObject fabricObject,
) {
  ctx.save();
  final props =
      control.commonRenderProps(ctx, left, top, fabricObject, styleOverride);
  final stroke = props.stroke,
      length = props.xSize,
      thickness = props.ySize,
      strokeWidth = fabricObject.borderScaleFactor * 2;

  ctx.rotate(degreesToRadians(control.angle));
  ctx.lineCap = 'round';
  ctx.lineJoin = 'round';

  void drawL() {
    ctx.beginPath();
    ctx.moveTo(length, 0);
    ctx.lineTo(0, 0);
    ctx.lineTo(0, length);
  }

  if (stroke) {
    ctx.lineWidth = thickness;
    drawL();
    ctx.stroke();
  }

  ctx.strokeStyle = ctx.fillStyle;
  ctx.lineWidth = stroke ? thickness - strokeWidth : thickness;
  drawL();
  ctx.stroke();

  ctx.restore();
}
