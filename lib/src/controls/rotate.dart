// Port of fabric.js `src/controls/rotate.ts`.

import 'dart:math' as math;

import '../constants.dart';
import '../event_type_defs.dart';
import '../shapes/object/fabric_object.dart';
import '../shapes/object/interactive_object.dart' show TOCoord;
import '../util/misc/radians_degrees_conversion.dart';
import 'control.dart';
import 'util.dart';
import 'wrap_with_fire_event.dart';
import 'wrap_with_fixed_anchor.dart';

/// Find the correct style for the control that is used for rotation.
/// this function is very simple and it just take care of not-allowed or standard cursor
/// @param {Event} eventData the javascript event that is causing the scale
/// @param {Control} control the control that is interested in the action
/// @param {FabricObject} fabricObject the fabric object that is interested in the action
/// @return {String} a valid css string for the cursor
String rotationStyleHandler(
  TPointerEvent eventData,
  Control control,
  FabricObject fabricObject,
  TOCoord coord,
) {
  if (fabricObject.lockRotation) {
    return NOT_ALLOWED_CURSOR;
  }
  return control.cursorStyle;
}

/// Action handler for rotation and snapping, without anchor point.
/// Needs to be wrapped with `wrapWithFixedAnchor` to be effective
/// @param {Event} eventData javascript event that is doing the transform
/// @param {Object} transform javascript object containing a series of information around the current transform
/// @param {number} x current mouse x position, canvas normalized
/// @param {number} y current mouse y position, canvas normalized
/// @return {Boolean} true if some change happened
/// @private
bool _rotateObjectWithSnapping(
  TPointerEvent eventData,
  Transform transform,
  double x,
  double y,
) {
  final target = transform.target,
      ex = transform.ex,
      ey = transform.ey,
      theta = transform.theta;
  final pivotPoint =
      target.getPositionByOrigin(transform.originX, transform.originY);

  if (isLocked(target, 'lockRotation')) {
    return false;
  }

  final lastAngle = math.atan2(ey - pivotPoint.y, ex - pivotPoint.x),
      curAngle = math.atan2(y - pivotPoint.y, x - pivotPoint.x);
  var angle = radiansToDegrees(curAngle - lastAngle + theta);

  final snapAngleValue = target.snapAngle;
  if (snapAngleValue != null && snapAngleValue > 0) {
    final double snapAngle = snapAngleValue.toDouble(),
        snapThresholdValue = (target.snapThreshold ?? 0).toDouble(),
        snapThreshold =
            (snapThresholdValue == 0 || snapThresholdValue.isNaN)
                ? snapAngle
                : snapThresholdValue,
        rightAngleLocked = (angle / snapAngle).ceil() * snapAngle,
        leftAngleLocked = (angle / snapAngle).floor() * snapAngle;

    if ((angle - leftAngleLocked).abs() < snapThreshold) {
      angle = leftAngleLocked;
    } else if ((angle - rightAngleLocked).abs() < snapThreshold) {
      angle = rightAngleLocked;
    }
  }

  // normalize angle to positive value
  if (angle < 0) {
    angle = 360 + angle;
  }
  angle = angle.remainder(360);

  final hasRotated = target.angle != angle;
  // TODO: why aren't we using set?
  target.angle = angle;
  return hasRotated;
}

final TransformActionHandler rotationWithSnapping = wrapWithFireEvent(
  ROTATING,
  wrapWithFixedAnchor(_rotateObjectWithSnapping),
);
