// Port of fabric.js `packages/gradient-controls/src/linearGradientHandlers.ts`.
//
// PORT NOTES:
// * `Gradient<'linear'>` -> [Gradient] (its `coords` is a map with the keys
//   `x1`, `y1`, `x2`, `y2`).
// * The position handlers do not use `this` -> plain [ControlPositionHandler]
//   (the 4th parameter is the current control, like in `Control`).
// * [linearGradientControlLineRender] uses `this` (forwarded to
//   `renderCircleControl`) -> [ControlRendererWithThis], bound to the control
//   by `Control` when passed through the options.

import 'package:web/web.dart' as web;

import '../../common_methods.dart' show toDouble;
import '../../constants.dart';
import '../../controls/control.dart';
import '../../controls/control_rendering.dart';
import '../../event_type_defs.dart';
import '../../gradient/gradient.dart';
import '../../gradient/typedefs.dart';
import '../../point.dart';
import '../../shapes/object/fabric_object.dart';
import '../../typedefs.dart';
import '../../util/misc/cap_value.dart';
import '../../util/misc/matrix.dart';
import '../../util/misc/plane_change.dart';
import '../../util/misc/vectors.dart';

/// TS return type of the deduping block `commonGradientInfo`.
typedef _CommonGradientInfo = ({
  double width,
  double height,
  List<ColorStop> colorStops,
  GradientCoords coords,
  bool isPerc,
  TMat2D finalMatrix,
});

/// A deduping code block
_CommonGradientInfo _commonGradientInfo(
  FabricObject fabricObject,
  Gradient gradient,
) {
  final width = fabricObject.width, height = fabricObject.height;
  final colorStops = gradient.colorStops,
      coords = gradient.coords,
      gradientUnits = gradient.gradientUnits;
  final isPerc = gradientUnits == 'percentage';
  final matrix = fabricObject.calcTransformMatrix();
  final vpt = fabricObject.getViewportTransform();
  final finalMatrix = multiplyTransformMatrixArray([vpt, matrix]);
  return (
    width: width,
    height: height,
    colorStops: colorStops,
    coords: coords,
    isPerc: isPerc,
    finalMatrix: finalMatrix,
  );
}

double _coord(GradientCoords coords, String key) => toDouble(coords[key]);

ControlPositionHandler linearGradientColorPositionHandlerGenerator(
  Gradient gradient,
  int stopIndex,
) =>
    (
      Point dim, // currentDimension
      TMat2D finalMatrix,
      FabricObject fabricObject,
      Control currentControl,
    ) {
      final info = _commonGradientInfo(fabricObject, gradient);
      final width = info.width,
          height = info.height,
          isPerc = info.isPerc,
          coords = info.coords;
      final p1 = Point(
        _coord(coords, 'x1') * (isPerc ? width : 1) - width / 2,
        _coord(coords, 'y1') * (isPerc ? height : 1) - height / 2,
      );
      final p2 = Point(
        _coord(coords, 'x2') * (isPerc ? width : 1) - width / 2,
        _coord(coords, 'y2') * (isPerc ? height : 1) - height / 2,
      );
      final offset = info.colorStops[stopIndex].offset;
      return p1.lerp(p2, offset).transform(info.finalMatrix);
    };

/// [pointNumber] is `1` or `2`.
ControlPositionHandler linearGradientCoordPositionHandlerGenerator(
  Gradient gradient,
  int pointNumber,
) =>
    (
      Point dim, // currentDimension
      TMat2D finalMatrix,
      FabricObject fabricObject,
      Control currentControl,
    ) {
      final info = _commonGradientInfo(fabricObject, gradient);
      final width = info.width,
          height = info.height,
          isPerc = info.isPerc,
          coords = info.coords;

      return (pointNumber == 1
              ? Point(
                  _coord(coords, 'x1') * (isPerc ? width : 1) - width / 2,
                  _coord(coords, 'y1') * (isPerc ? height : 1) - height / 2,
                )
              : Point(
                  _coord(coords, 'x2') * (isPerc ? width : 1) - width / 2,
                  _coord(coords, 'y2') * (isPerc ? height : 1) - height / 2,
                ))
          .transform(info.finalMatrix);
    };

TransformActionHandler linearGradientColorActionHandlerGenerator(
  Gradient gradient,
  int colorIndex,
) =>
    (TPointerEvent eventData, Transform transform, double x, double y) {
      final target = transform.target;
      final info = _commonGradientInfo(target, gradient);
      final width = info.width, height = info.height, isPerc = info.isPerc;
      final x1 = _coord(info.coords, 'x1'),
          x2 = _coord(info.coords, 'x2'),
          y1 = _coord(info.coords, 'y1'),
          y2 = _coord(info.coords, 'y2');

      // find point in the space inside the object.
      final point = sendPointToPlane(
        Point(x, y),
        null,
        target.calcTransformMatrix(),
      ).add(Point(width / 2, height / 2));

      final p1 = Point(x1 * (isPerc ? width : 1), y1 * (isPerc ? height : 1));
      final v = createVector(
        p1,
        Point(x2 * (isPerc ? width : 1), y2 * (isPerc ? height : 1)),
      );
      final u = createVector(p1, point);
      final t = dotProduct(u, v) / dotProduct(v, v);
      info.colorStops[colorIndex].offset = capValue(0, t, 1);
      target.set('dirty', true);
      return true;
    };

/// [pointIndex] is `1` or `2`.
TransformActionHandler linearGradientCoordsActionHandlerGenerator(
  Gradient gradient,
  int pointIndex,
) =>
    (TPointerEvent eventData, Transform transform, double x, double y) {
      final target = transform.target;
      final info = _commonGradientInfo(target, gradient);
      final width = info.width,
          height = info.height,
          isPerc = info.isPerc,
          coords = info.coords;
      // find point in the space inside the object.
      final point = sendPointToPlane(
        Point(x, y),
        null,
        target.calcTransformMatrix(),
      ).add(Point(width / 2, height / 2));
      if (pointIndex == 1) {
        coords['x1'] = point.x / (isPerc ? width : 1);
        coords['y1'] = point.y / (isPerc ? height : 1);
      }

      if (pointIndex == 2) {
        coords['x2'] = point.x / (isPerc ? width : 1);
        coords['y2'] = point.y / (isPerc ? height : 1);
      }
      target.set('dirty', true);
      return true;
    };

ControlRendererWithThis linearGradientControlLineRender(Gradient gradient) => (
      Control control,
      web.CanvasRenderingContext2D ctx,
      double left,
      double top,
      ControlRenderingStyleOverride styleOverride,
      FabricObject fabricObject,
    ) {
      // we are position in center of coords.x1/y1
      ctx.save();
      final info = _commonGradientInfo(fabricObject, gradient);
      final width = info.width,
          height = info.height,
          isPerc = info.isPerc,
          coords = info.coords;
      final finalP = sendPointToPlane(
        Point(
          _coord(coords, 'x2') * (isPerc ? width : 1) - width / 2,
          _coord(coords, 'y2') * (isPerc ? height : 1) - height / 2,
        ),
        multiplyTransformMatrices(
          fabricObject.canvas?.viewportTransform ?? iMatrix,
          fabricObject.calcTransformMatrix(),
        ),
      );
      ctx.lineWidth = fabricObject.borderScaleFactor;
      ctx.beginPath();
      ctx.moveTo(left, top);
      ctx.lineTo(finalP.x, finalP.y);
      ctx.stroke();
      renderCircleControl(
        control,
        ctx,
        left,
        top,
        styleOverride,
        fabricObject,
      );
      ctx.restore();
    };
