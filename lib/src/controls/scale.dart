// Port of fabric.js `src/controls/scale.ts`.
//
// PORT NOTE: TS `ScaleTransform` (`Transform & { gestureScale?, signX?, signY? }`)
// uses the nullable fields declared on [Transform].

import '../canvas/canvas.dart';
import '../constants.dart';
import '../event_type_defs.dart';
import '../shapes/object/fabric_object.dart';
import '../shapes/object/interactive_object.dart' show TOCoord;
import 'control.dart';
import 'util.dart';
import 'wrap_with_fire_event.dart';
import 'wrap_with_fixed_anchor.dart';

/// TS: `Transform & { gestureScale?: number; signX?: number; signY?: number }`
typedef ScaleTransform = Transform;

/// TS: `TAxis | 'equally' | '' | undefined`
typedef ScaleBy = String?;

/// Inspect event and fabricObject properties to understand if the scaling action
/// @param {Event} eventData from the user action
/// @param {FabricObject} fabricObject the fabric object about to scale
/// @return {Boolean} true if scale is proportional
bool scaleIsProportional(
  TPointerEvent eventData,
  FabricObject fabricObject,
) {
  final canvas = fabricObject.canvas as Canvas,
      uniformIsToggled = readModifierKey(eventData, canvas.uniScaleKey);
  return (canvas.uniformScaling && !uniformIsToggled) ||
      (!canvas.uniformScaling && uniformIsToggled);
}

/// Inspect fabricObject to understand if the current scaling action is allowed
/// @param {FabricObject} fabricObject the fabric object about to scale
/// @param {String} by 'x' or 'y' or ''
/// @param {Boolean} scaleProportionally true if we are trying to scale proportionally
/// @return {Boolean} true if scaling is not allowed at current conditions
bool scalingIsForbidden(
  FabricObject fabricObject,
  ScaleBy by,
  bool scaleProportionally,
) {
  final lockX = isLocked(fabricObject, 'lockScalingX'),
      lockY = isLocked(fabricObject, 'lockScalingY');
  if (lockX && lockY) {
    return true;
  }
  if ((by == null || by.isEmpty) && (lockX || lockY) && scaleProportionally) {
    return true;
  }
  if (lockX && by == 'x') {
    return true;
  }
  if (lockY && by == 'y') {
    return true;
  }
  // code crashes because of a division by 0 if a 0 sized object is scaled
  // forbid to prevent scaling to happen. ISSUE-9475
  final width = fabricObject.width,
      height = fabricObject.height,
      strokeWidth = fabricObject.strokeWidth;
  if (width == 0 && strokeWidth == 0 && by != 'y') {
    return true;
  }
  if (height == 0 && strokeWidth == 0 && by != 'x') {
    return true;
  }
  return false;
}

const List<String> _scaleMap = ['e', 'se', 's', 'sw', 'w', 'nw', 'n', 'ne', 'e'];

/// return the correct resize cursor for the control position, regardless of scaling locks.
/// Used by controls that change dimensions (e.g. width) instead of scale.
/// @param {Event} eventData the javascript event that is causing the resize
/// @param {Control} control the control that is interested in the action
/// @param {FabricObject} fabricObject the fabric object that is interested in the action
/// @return {String} a valid css string for the cursor
String resizeCursorStyleHandler(
  TPointerEvent eventData,
  Control control,
  FabricObject fabricObject,
  TOCoord coord,
) {
  final n = findCornerQuadrant(fabricObject, control, coord);
  return '${_scaleMap[n]}-resize';
}

/// return the correct cursor style for the scale action
/// @param {Event} eventData the javascript event that is causing the scale
/// @param {Control} control the control that is interested in the action
/// @param {FabricObject} fabricObject the fabric object that is interested in the action
/// @return {String} a valid css string for the cursor
String scaleCursorStyleHandler(
  TPointerEvent eventData,
  Control control,
  FabricObject fabricObject,
  TOCoord coord,
) {
  final scaleProportionally = scaleIsProportional(eventData, fabricObject),
      by = control.x != 0 && control.y == 0
          ? 'x'
          : control.x == 0 && control.y != 0
              ? 'y'
              : '';
  if (scalingIsForbidden(fabricObject, by, scaleProportionally)) {
    return NOT_ALLOWED_CURSOR;
  }
  return resizeCursorStyleHandler(eventData, control, fabricObject, coord);
}

/// JS `a || b` for nullable numbers.
double _or(double? a, double b) =>
    (a == null || a == 0 || a.isNaN) ? b : a;

/// JS `Math.sign`
double _sign(double v) => v.isNaN ? v : (v > 0 ? 1 : (v < 0 ? -1 : v));

/// Basic scaling logic, reused with different constrain for scaling X,Y, freely or equally.
/// Needs to be wrapped with `wrapWithFixedAnchor` to be effective
/// @param {Event} eventData javascript event that is doing the transform
/// @param {Object} transform javascript object containing a series of information around the current transform
/// @param {number} x current mouse x position, canvas normalized
/// @param {number} y current mouse y position, canvas normalized
/// @param {Object} options additional information for scaling
/// @param {String} options.by 'x', 'y', 'equally' or '' to indicate type of scaling
/// @return {Boolean} true if some change happened
/// @private
bool _scaleObject(
  TPointerEvent eventData,
  ScaleTransform transform,
  double x,
  double y, {
  ScaleBy by,
}) {
  final target = transform.target,
      scaleProportionally = scaleIsProportional(eventData, target),
      forbidScaling = scalingIsForbidden(target, by, scaleProportionally);
  double scaleX, scaleY;
  final hasBy = by != null && by.isNotEmpty;

  if (forbidScaling) {
    return false;
  }
  final gestureScale = transform.gestureScale;
  if (gestureScale != null && gestureScale != 0 && !gestureScale.isNaN) {
    scaleX = transform.scaleX * gestureScale;
    scaleY = transform.scaleY * gestureScale;
  } else {
    final newPoint = getLocalPoint(
      transform,
      transform.originX,
      transform.originY,
      x,
      y,
    );
    // use of sign: We use sign to detect change of direction of an action. sign usually change when
    // we cross the origin point with the mouse. So a scale flip for example. There is an issue when scaling
    // by center and scaling using one middle control ( default: mr, mt, ml, mb), the mouse movement can easily
    // cross many time the origin point and flip the object. so we need a way to filter out the noise.
    // This ternary here should be ok to filter out X scaling when we want Y only and vice versa.
    final signX =
        by == 'y' ? 1.0 : _sign(_or(newPoint.x, _or(transform.signX, 1)));
    final signY =
        by == 'x' ? 1.0 : _sign(_or(newPoint.y, _or(transform.signY, 1)));
    if (transform.signX == null || transform.signX == 0) {
      transform.signX = signX;
    }
    if (transform.signY == null || transform.signY == 0) {
      transform.signY = signY;
    }

    if (isLocked(target, 'lockScalingFlip') &&
        (transform.signX != signX || transform.signY != signY)) {
      return false;
    }

    final dim = target.$getTransformedDimensions();
    // missing detection of flip and logic to switch the origin
    if (scaleProportionally && !hasBy) {
      // uniform scaling
      final distance = newPoint.x.abs() + newPoint.y.abs(),
          original = transform.original,
          originalDistance =
              ((dim.x * original.scaleX) / target.scaleX).abs() +
                  ((dim.y * original.scaleY) / target.scaleY).abs(),
          scale = distance / originalDistance;
      scaleX = original.scaleX * scale;
      scaleY = original.scaleY * scale;
    } else {
      scaleX = ((newPoint.x * target.scaleX) / dim.x).abs();
      scaleY = ((newPoint.y * target.scaleY) / dim.y).abs();
    }
    // if we are scaling by center, we need to double the scale
    if (isTransformCentered(transform)) {
      scaleX *= 2;
      scaleY *= 2;
    }
    if (transform.signX != signX && by != 'y') {
      transform.originX = invertOrigin(transform.originX);
      scaleX *= -1;
      transform.signX = signX;
    }
    if (transform.signY != signY && by != 'x') {
      transform.originY = invertOrigin(transform.originY);
      scaleY *= -1;
      transform.signY = signY;
    }
  }
  // minScale is taken care of in the setter.
  final oldScaleX = target.scaleX, oldScaleY = target.scaleY;
  if (hasBy) {
    // forbidden cases already handled on top here.
    if (by == 'x') target.set(SCALE_X, scaleX);
    if (by == 'y') target.set(SCALE_Y, scaleY);
  } else {
    if (!isLocked(target, 'lockScalingX')) target.set(SCALE_X, scaleX);
    if (!isLocked(target, 'lockScalingY')) target.set(SCALE_Y, scaleY);
  }
  return oldScaleX != target.scaleX || oldScaleY != target.scaleY;
}

/// Generic scaling logic, to scale from corners either equally or freely.
/// Needs to be wrapped with `wrapWithFixedAnchor` to be effective
/// @param {Event} eventData javascript event that is doing the transform
/// @param {Object} transform javascript object containing a series of information around the current transform
/// @param {number} x current mouse x position, canvas normalized
/// @param {number} y current mouse y position, canvas normalized
/// @return {Boolean} true if some change happened
bool scaleObjectFromCorner(
  TPointerEvent eventData,
  Transform transform,
  double x,
  double y,
) {
  return _scaleObject(eventData, transform, x, y);
}

/// Scaling logic for the X axis.
/// Needs to be wrapped with `wrapWithFixedAnchor` to be effective
/// @param {Event} eventData javascript event that is doing the transform
/// @param {Object} transform javascript object containing a series of information around the current transform
/// @param {number} x current mouse x position, canvas normalized
/// @param {number} y current mouse y position, canvas normalized
/// @return {Boolean} true if some change happened
bool _scaleObjectX(
    TPointerEvent eventData, Transform transform, double x, double y) {
  return _scaleObject(eventData, transform, x, y, by: 'x');
}

/// Scaling logic for the Y axis.
/// Needs to be wrapped with `wrapWithFixedAnchor` to be effective
/// @param {Event} eventData javascript event that is doing the transform
/// @param {Object} transform javascript object containing a series of information around the current transform
/// @param {number} x current mouse x position, canvas normalized
/// @param {number} y current mouse y position, canvas normalized
/// @return {Boolean} true if some change happened
bool _scaleObjectY(
    TPointerEvent eventData, Transform transform, double x, double y) {
  return _scaleObject(eventData, transform, x, y, by: 'y');
}

final TransformActionHandler scalingEqually = wrapWithFireEvent(
  SCALING,
  wrapWithFixedAnchor(scaleObjectFromCorner),
);

final TransformActionHandler scalingX = wrapWithFireEvent(
  SCALING,
  wrapWithFixedAnchor(_scaleObjectX),
);

final TransformActionHandler scalingY = wrapWithFireEvent(
  SCALING,
  wrapWithFixedAnchor(_scaleObjectY),
);
