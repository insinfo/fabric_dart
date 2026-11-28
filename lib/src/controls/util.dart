// Port of fabric.js `src/controls/util.ts`.

import '../canvas/canvas.dart';
import '../constants.dart';
import '../event_type_defs.dart';
import '../point.dart';
import '../shapes/object/fabric_object.dart';
import '../shapes/object/interactive_object.dart' show TOCoord;
import '../typedefs.dart';
import '../util/misc/plane_change.dart';
import '../util/misc/radians_degrees_conversion.dart';
import '../util/misc/resolve_origin.dart';
import '../util/misc/vectors.dart';
import 'control.dart';

// ignore_for_file: constant_identifier_names

const String NOT_ALLOWED_CURSOR = 'not-allowed';

/// @param {Boolean} alreadySelected true if target is already selected
/// @param {String} corner a string representing the corner ml, mr, tl ...
/// @param {Event} e Event object
/// @param {FabricObject} [target] inserted back to help overriding. Unused
String getActionFromCorner(
  bool alreadySelected,
  String? corner,
  TPointerEvent e,
  FabricObject target,
) {
  if (corner == null || corner.isEmpty || !alreadySelected) {
    return 'drag';
  }
  final control = target.controls[corner]!;
  return control.getActionName(e, control, target);
}

/// Checks if transform is centered
/// @param {Object} transform transform data
/// @return {Boolean} true if transform is centered
bool isTransformCentered(Transform transform) {
  return resolveOrigin(transform.originX) == resolveOrigin(CENTER) &&
      resolveOrigin(transform.originY) == resolveOrigin(CENTER);
}

double invertOrigin(Object origin) {
  return -resolveOrigin(origin) + 0.5;
}

/// TS: `target[lockingKey]` where lockingKey is one of
/// `'lockMovementX' | 'lockMovementY' | 'lockRotation' | 'lockScalingX' |
/// 'lockScalingY' | 'lockSkewingX' | 'lockSkewingY' | 'lockScalingFlip'`
bool isLocked(FabricObject target, String lockingKey) =>
    target.getProperty(lockingKey) == true;

/// TS: `commonEventInfo: TransformAction<Transform, BasicTransformEvent>`
BasicTransformEvent commonEventInfo(
    TPointerEvent eventData, Transform transform, double x, double y) {
  return <String, dynamic>{
    'e': eventData,
    'transform': transform,
    'pointer': Point(x, y),
  };
}

/// Combine control position and object angle to find the control direction compared
/// to the object center.
/// @param {FabricObject} fabricObject the fabric object for which we are rendering controls
/// @param {Control} control the control class
/// @return {Number} 0 - 7 a quadrant number
int findCornerQuadrant(
  FabricObject fabricObject,
  Control control,
  TOCoord coord,
) {
  final target = coord;
  final center = sendPointToPlane(
    fabricObject.getCenterPoint(),
    (fabricObject.canvas as Canvas).viewportTransform,
  );
  final angle = calcVectorRotation(createVector(center, target)) + twoMathPi;
  return _jsRound((angle % twoMathPi) / quarterPI);
}

/// JS `Math.round` (rounds .5 towards +∞).
int _jsRound(double v) => (v + 0.5).floor();

/// @returns the normalized point (rotated relative to center) in local coordinates
Point _normalizePoint(
  FabricObject target,
  Point point,
  Object? originX,
  Object? originY,
) {
  final center = target.getRelativeCenterPoint(),
      p = originX != null && originY != null
          ? target.translateToGivenOrigin(
              center,
              CENTER,
              CENTER,
              originX,
              originY,
            )
          : Point(target.left, target.top),
      p2 = target.angle != 0
          ? point.rotate(-degreesToRadians(target.angle), center)
          : point;
  return p2.subtract(p);
}

/// Transforms a point to the offset from the given origin
/// @param {Object} transform
/// @param {String} originX
/// @param {String} originY
/// @param {number} x
/// @param {number} y
/// @return {Fabric.Point} the normalized point
/// PORT NOTE: origins are nullable because TS callers may pass `undefined`
/// (handled by `normalizePoint`, which then uses `left`/`top`).
Point getLocalPoint(
  Transform transform,
  TOriginX? originX,
  TOriginY? originY,
  double x,
  double y,
) {
  final target = transform.target, corner = transform.corner;
  final control = target.controls[corner]!;
  final canvas = target.canvas;
  final zoomValue = canvas?.getZoom() ?? 0;
  final zoom = (zoomValue == 0 || zoomValue.isNaN) ? 1 : zoomValue,
      padding = target.padding / zoom,
      localPoint = _normalizePoint(target, Point(x, y), originX, originY);
  if (localPoint.x >= padding) {
    localPoint.x -= padding;
  }
  if (localPoint.x <= -padding) {
    localPoint.x += padding;
  }
  if (localPoint.y >= padding) {
    localPoint.y -= padding;
  }
  if (localPoint.y <= -padding) {
    localPoint.y += padding;
  }
  localPoint.x -= control.offsetX;
  localPoint.y -= control.offsetY;
  return localPoint;
}

/// Port helper: TS `point[axis]` with `axis: 'x' | 'y'`.
double pointAxis(Point point, String axis) => axis == 'x' ? point.x : point.y;
