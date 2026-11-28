// Port of fabric.js `src/controls/controlRendering.ts`.

import 'package:web/web.dart' as web;

import '../constants.dart';
import '../shapes/object/fabric_object.dart';
import 'control.dart';

/// TS: `Partial<Pick<InteractiveFabricObject, 'cornerStyle' | 'cornerSize' |
/// 'cornerColor' | 'cornerStrokeColor' | 'cornerDashArray' | 'transparentCorners'>>`
///
/// PORT NOTE: a `Map<String, dynamic>` with those keys (it is spread/merged
/// with other style override keys by `InteractiveFabricObject._renderControls`).
typedef ControlRenderingStyleOverride = Map<String, dynamic>;

/// TS: `ControlRenderer<O>`
typedef ControlRenderer = void Function(
  web.CanvasRenderingContext2D ctx,
  double left,
  double top,
  ControlRenderingStyleOverride styleOverride,
  FabricObject fabricObject,
);

/// A [ControlRenderer] that receives the control explicitly (TS functions
/// declared with `this: Control`, invoked with `.call(control, ...)`).
typedef ControlRendererWithThis = void Function(
  Control control,
  web.CanvasRenderingContext2D ctx,
  double left,
  double top,
  ControlRenderingStyleOverride styleOverride,
  FabricObject fabricObject,
);

/// Render a round control, as per fabric features.
/// This function is written to respect object properties like transparentCorners, cornerSize
/// cornerColor, cornerStrokeColor
/// plus the addition of offsetY and offsetX.
/// @param {CanvasRenderingContext2D} ctx context to render on
/// @param {Number} left x coordinate where the control center should be
/// @param {Number} top y coordinate where the control center should be
/// @param {Object} styleOverride override for FabricObject controls style
/// @param {FabricObject} fabricObject the fabric object for which we are rendering controls
///
/// PORT NOTE: TS `this: Control` is the explicit first parameter.
void renderCircleControl(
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
  final xSize = props.xSize, ySize = props.ySize;
  var size = xSize;
  // TODO: use proper ellipse code.
  if (xSize > ySize) {
    ctx.scale(1.0, ySize / xSize);
  } else if (ySize > xSize) {
    size = ySize;
    ctx.scale(xSize / ySize, 1.0);
  }
  ctx.beginPath();
  ctx.arc(0, 0, size / 2, 0, twoMathPi, false);
  if (props.opName == STROKE) {
    ctx.stroke();
  } else {
    ctx.fill();
  }
  if (props.stroke) {
    ctx.stroke();
  }
  ctx.restore();
}

/// Render a square control, as per fabric features.
/// This function is written to respect object properties like transparentCorners, cornerSize
/// cornerColor, cornerStrokeColor
/// plus the addition of offsetY and offsetX.
/// @param {CanvasRenderingContext2D} ctx context to render on
/// @param {Number} left x coordinate where the control center should be
/// @param {Number} top y coordinate where the control center should be
/// @param {Object} styleOverride override for FabricObject controls style
/// @param {FabricObject} fabricObject the fabric object for which we are rendering controls
///
/// PORT NOTE: TS `this: Control` is the explicit first parameter.
void renderSquareControl(
  Control control,
  web.CanvasRenderingContext2D ctx,
  double left,
  double top,
  ControlRenderingStyleOverride styleOverride,
  FabricObject fabricObject,
) {
  ctx.save();
  final props = control.commonRenderProps(
          ctx, left, top, fabricObject, styleOverride),
      xSize = props.xSize,
      ySize = props.ySize,
      xSizeBy2 = xSize / 2,
      ySizeBy2 = ySize / 2;
  // this does not work, and fixed with ( && ) does not make sense.
  // to have real transparent corners we need the controls on upperCanvas
  // transparentCorners || ctx.clearRect(-xSizeBy2, -ySizeBy2, xSize, ySize);
  if (props.opName == STROKE) {
    ctx.strokeRect(-xSizeBy2, -ySizeBy2, xSize, ySize);
  } else {
    ctx.fillRect(-xSizeBy2, -ySizeBy2, xSize, ySize);
  }
  if (props.stroke) {
    ctx.strokeRect(-xSizeBy2, -ySizeBy2, xSize, ySize);
  }
  ctx.restore();
}
