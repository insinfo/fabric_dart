// Port of fabric.js `src/controls/skew.ts`.

import 'dart:math' as math;

import '../constants.dart';
import '../event_type_defs.dart';
import '../point.dart';
import '../shapes/object/fabric_object.dart';
import '../shapes/object/interactive_object.dart' show TOCoord;
import '../util/misc/radians_degrees_conversion.dart';
import '../util/misc/resolve_origin.dart';
import 'control.dart';
import 'util.dart';
import 'wrap_with_fire_event.dart';
import 'wrap_with_fixed_anchor.dart';

/// TS: `Transform & { skewingSide: -1 | 1 }` (uses [Transform.skewingSide]).
typedef SkewTransform = Transform;

class _AxisKeys {
  const _AxisKeys({
    required this.counterAxis,
    required this.scale,
    required this.skew,
    required this.lockSkewing,
    required this.origin,
    required this.flip,
  });

  final String counterAxis;
  final String scale;
  final String skew;
  final String lockSkewing;
  final String origin;
  final String flip;
}

const Map<String, _AxisKeys> _AXIS_KEYS = {
  'x': _AxisKeys(
    counterAxis: 'y',
    scale: SCALE_X,
    skew: SKEW_X,
    lockSkewing: 'lockSkewingX',
    origin: 'originX',
    flip: 'flipX',
  ),
  'y': _AxisKeys(
    counterAxis: 'x',
    scale: SCALE_Y,
    skew: SKEW_Y,
    lockSkewing: 'lockSkewingY',
    origin: 'originY',
    flip: 'flipY',
  ),
};

const List<String> _skewMap = ['ns', 'nesw', 'ew', 'nwse'];

/// return the correct cursor style for the skew action
/// @param {Event} eventData the javascript event that is causing the scale
/// @param {Control} control the control that is interested in the action
/// @param {FabricObject} fabricObject the fabric object that is interested in the action
/// @return {String} a valid css string for the cursor
String skewCursorStyleHandler(
  TPointerEvent eventData,
  Control control,
  FabricObject fabricObject,
  TOCoord coord,
) {
  if (control.x != 0 && isLocked(fabricObject, 'lockSkewingY')) {
    return NOT_ALLOWED_CURSOR;
  }
  if (control.y != 0 && isLocked(fabricObject, 'lockSkewingX')) {
    return NOT_ALLOWED_CURSOR;
  }
  final n = findCornerQuadrant(fabricObject, control, coord) % 4;
  return '${_skewMap[n]}-resize';
}

double _num(Object? v) => (v as num).toDouble();

/// Since skewing is applied before scaling, calculations are done in a scaleless plane
/// @see https://github.com/fabricjs/fabric.js/pull/8380
bool _skewObject(
  String axis,
  SkewTransform transform,
  Point pointer,
) {
  final target = transform.target,
      ex = transform.ex,
      ey = transform.ey,
      skewingSide = transform.skewingSide!;
  final skewKey = _AXIS_KEYS[axis]!.skew,
      offset = pointAxis(
          pointer
              .subtract(Point(ex, ey))
              .divide(Point(target.scaleX, target.scaleY)),
          axis),
      skewingBefore = _num(target.getProperty(skewKey)),
      skewingStart = _num(transform[skewKey]),
      shearingStart = math.tan(degreesToRadians(skewingStart)),
      // let a, b be the size of target
      // let a' be the value of a after applying skewing
      // then:
      // a' = a + b * skewA => skewA = (a' - a) / b
      // the value b is tricky since skewY is applied before skewX
      b = axis == 'y'
          ? target.$getTransformedDimensions(<String, dynamic>{
              'scaleX': 1,
              'scaleY': 1,
              // since skewY is applied before skewX, b (=width) is not affected by skewX
              'skewX': 0,
            }).x
          : target.$getTransformedDimensions(<String, dynamic>{
              'scaleX': 1,
              'scaleY': 1,
            }).y;

  final shearing = (2 * offset * skewingSide) /
          // we max out fractions to safeguard from asymptotic behavior
          math.max(b, 1) +
      // add starting state
      shearingStart;

  final skewing = radiansToDegrees(math.atan(shearing));

  target.set(skewKey, skewing);
  final changed = skewingBefore != _num(target.getProperty(skewKey));

  if (changed && axis == 'y') {
    // we don't want skewing to affect scaleX
    // so we factor it by the inverse skewing diff to make it seem unchanged to the viewer
    final skewX = target.skewX,
        scaleX = target.scaleX,
        dimBefore = target
            .$getTransformedDimensions(<String, dynamic>{'skewY': skewingBefore}),
        dimAfter = target.$getTransformedDimensions(),
        compensationFactor = skewX == 0 ? 1 : dimBefore.x / dimAfter.x;
    if (compensationFactor != 1) {
      target.set(SCALE_X, compensationFactor * scaleX);
    }
  }

  return changed;
}

/// Wrapped Action handler for skewing on a given axis, takes care of the
/// skew direction and determines the correct transform origin for the anchor point
/// @param {Event} eventData javascript event that is doing the transform
/// @param {Object} transform javascript object containing a series of information around the current transform
/// @param {number} x current mouse x position, canvas normalized
/// @param {number} y current mouse y position, canvas normalized
/// @return {Boolean} true if some change happened
bool _skewHandler(
  String axis,
  TPointerEvent eventData,
  Transform transform,
  double x,
  double y,
) {
  final target = transform.target, keys = _AXIS_KEYS[axis]!;
  final counterAxis = keys.counterAxis,
      originKey = keys.origin,
      lockSkewingKey = keys.lockSkewing,
      skewKey = keys.skew,
      flipKey = keys.flip;
  if (isLocked(target, lockSkewingKey)) {
    return false;
  }

  final counterKeys = _AXIS_KEYS[counterAxis]!;
  final counterOriginKey = counterKeys.origin,
      counterFlipKey = counterKeys.flip,
      counterOriginFactor = resolveOrigin(transform[counterOriginKey]!) *
          (target.getProperty(counterFlipKey) == true ? -1 : 1),
      // if the counter origin is top/left (= -0.5) then we are skewing x/y values on the bottom/right side of target respectively.
      // if the counter origin is bottom/right (= 0.5) then we are skewing x/y values on the top/left side of target respectively.
      // skewing direction on the top/left side of target is OPPOSITE to the direction of the movement of the pointer,
      // so we factor skewing direction by this value.
      skewingSide = -counterOriginFactor.sign *
          (target.getProperty(flipKey) == true ? -1 : 1),
      targetSkew = _num(target.getProperty(skewKey)),
      skewingDirection = ((targetSkew == 0 &&
                      // in case skewing equals 0 we use the pointer offset from target center to determine the direction of skewing
                      pointAxis(getLocalPoint(transform, CENTER, CENTER, x, y),
                              axis) >
                          0) ||
                  // in case target has skewing we use that as the direction
                  targetSkew > 0
              ? 1
              : -1) *
          skewingSide,
      // anchor to the opposite side of the skewing direction
      // normalize value from [-1, 1] to origin value [0, 1]
      origin = -skewingDirection * 0.5 + 0.5;

  final finalHandler = wrapWithFireEvent(
    SKEWING,
    wrapWithFixedAnchor((eventData, transform, x, y) =>
        _skewObject(axis, transform, Point(x, y))),
  );

  final skewTransform = Transform.from(transform)
    ..[originKey] = origin
    ..skewingSide = skewingSide.toDouble();

  return finalHandler(eventData, skewTransform, x, y);
}

/// Wrapped Action handler for skewing on the X axis, takes care of the
/// skew direction and determines the correct transform origin for the anchor point
/// @param {Event} eventData javascript event that is doing the transform
/// @param {Object} transform javascript object containing a series of information around the current transform
/// @param {number} x current mouse x position, canvas normalized
/// @param {number} y current mouse y position, canvas normalized
/// @return {Boolean} true if some change happened
bool skewHandlerX(
  TPointerEvent eventData,
  Transform transform,
  double x,
  double y,
) {
  return _skewHandler('x', eventData, transform, x, y);
}

/// Wrapped Action handler for skewing on the Y axis, takes care of the
/// skew direction and determines the correct transform origin for the anchor point
/// @param {Event} eventData javascript event that is doing the transform
/// @param {Object} transform javascript object containing a series of information around the current transform
/// @param {number} x current mouse x position, canvas normalized
/// @param {number} y current mouse y position, canvas normalized
/// @return {Boolean} true if some change happened
bool skewHandlerY(
  TPointerEvent eventData,
  Transform transform,
  double x,
  double y,
) {
  return _skewHandler('y', eventData, transform, x, y);
}
