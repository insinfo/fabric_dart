// Port of fabric.js `src/controls/changeWidth.ts`.

import 'dart:math' as math;

import '../constants.dart';
import '../event_type_defs.dart';
import '../util/misc/resolve_origin.dart';
import 'util.dart';
import 'wrap_with_fire_event.dart';
import 'wrap_with_fixed_anchor.dart';

/// [dimension]: `'width' | 'height'`, [origin]: `'originX' | 'originY'`,
/// [xorY]: `'x' | 'y'`, [scale]: `'scaleX' | 'scaleY'`.
TransformActionHandler changeObjectDimensionGen(
  String dimension,
  String origin,
  String xorY,
  String scale,
) =>
    (eventData, transform, x, y) {
      final localPoint = getLocalPoint(
        transform,
        transform.originX,
        transform.originY,
        x,
        y,
      );
      final localPointValue = pointAxis(localPoint, xorY);
      //  make sure the control changes width ONLY from it's side of target
      final originValue = resolveOrigin(transform[origin]!);
      if (originValue == 0 ||
          (originValue > 0 && localPointValue < 0) ||
          (originValue < 0 && localPointValue > 0)) {
        final target = transform.target;
        final targetScale = (target.getProperty(scale) as num).toDouble();
        final strokePadding =
                target.strokeWidth / (target.strokeUniform ? targetScale : 1),
            multiplier = isTransformCentered(transform) ? 2 : 1,
            oldWidth = target.getProperty(dimension),
            newWidth =
                ((localPointValue * multiplier) / targetScale).abs() -
                    strokePadding;
        target.set(dimension, math.max(newWidth, 1.0));
        //  check against actual target width in case `newWidth` was rejected
        return oldWidth != target.getProperty(dimension);
      }
      return false;
    };

/// Action handler to change object's width
/// Needs to be wrapped with `wrapWithFixedAnchor` to be effective
/// You want to use this only if you are building a new control handler and you want
/// to reuse some logic. use "changeWidth" if you are looking to just use a control for width
/// @param {Event} eventData javascript event that is doing the transform
/// @param {Object} transform javascript object containing a series of information around the current transform
/// @param {number} x current mouse x position, canvas normalized
/// @param {number} y current mouse y position, canvas normalized
/// @return {Boolean} true if some change happened
final TransformActionHandler changeObjectWidth =
    changeObjectDimensionGen('width', 'originX', 'x', 'scaleX');

/// Action handler to change object's height
/// Needs to be wrapped with `wrapWithFixedAnchor` to be effective
/// You want to use this only if you are building a new control handler and you want
/// to reuse some logic. use "changeHeight" if you are looking to just use a control for height
/// @param {Event} eventData javascript event that is doing the transform
/// @param {Object} transform javascript object containing a series of information around the current transform
/// @param {number} x current mouse x position, canvas normalized
/// @param {number} y current mouse y position, canvas normalized
/// @return {Boolean} true if some change happened
final TransformActionHandler changeObjectHeight =
    changeObjectDimensionGen('height', 'originY', 'y', 'scaleY');

/// Control handler for changing width
final TransformActionHandler changeWidth = wrapWithFireEvent(
  RESIZING,
  wrapWithFixedAnchor(changeObjectWidth),
);

/// Control handler for changing height
final TransformActionHandler changeHeight = wrapWithFireEvent(
  RESIZING,
  wrapWithFixedAnchor(changeObjectHeight),
);
