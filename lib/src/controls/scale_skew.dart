// Port of fabric.js `src/controls/scaleSkew.ts`.

import '../canvas/canvas.dart';
import '../constants.dart';
import '../event_type_defs.dart';
import '../shapes/object/fabric_object.dart';
import '../shapes/object/interactive_object.dart' show TOCoord;
import 'control.dart';
import 'scale.dart';
import 'skew.dart';

bool _isAltAction(TPointerEvent eventData, FabricObject target) {
  return readModifierKey(eventData, (target.canvas as Canvas).altActionKey);
}

/// Inspect event, control and fabricObject to return the correct action name
/// @param {Event} eventData the javascript event that is causing the scale
/// @param {Control} control the control that is interested in the action
/// @param {FabricObject} fabricObject the fabric object that is interested in the action
/// @return {String} an action name
String scaleOrSkewActionName(
  TPointerEvent eventData,
  Control control,
  FabricObject fabricObject,
) {
  final isAlternative = _isAltAction(eventData, fabricObject);
  if (control.x == 0) {
    // then is scaleY or skewX
    return isAlternative ? SKEW_X : SCALE_Y;
  }
  if (control.y == 0) {
    // then is scaleY or skewX
    return isAlternative ? SKEW_Y : SCALE_X;
  }
  return '';
}

/// Combine skew and scale style handlers to cover fabric standard use case
/// @param {Event} eventData the javascript event that is causing the scale
/// @param {Control} control the control that is interested in the action
/// @param {FabricObject} fabricObject the fabric object that is interested in the action
/// @return {String} a valid css string for the cursor
String scaleSkewCursorStyleHandler(
  TPointerEvent eventData,
  Control control,
  FabricObject fabricObject,
  TOCoord coord,
) {
  return _isAltAction(eventData, fabricObject)
      ? skewCursorStyleHandler(eventData, control, fabricObject, coord)
      : scaleCursorStyleHandler(eventData, control, fabricObject, coord);
}

/// Composed action handler to either scale X or skew Y
/// Needs to be wrapped with `wrapWithFixedAnchor` to be effective
/// @param {Event} eventData javascript event that is doing the transform
/// @param {Object} transform javascript object containing a series of information around the current transform
/// @param {number} x current mouse x position, canvas normalized
/// @param {number} y current mouse y position, canvas normalized
/// @return {Boolean} true if some change happened
bool scalingXOrSkewingY(
  TPointerEvent eventData,
  Transform transform,
  double x,
  double y,
) {
  return _isAltAction(eventData, transform.target)
      ? skewHandlerY(eventData, transform, x, y)
      : scalingX(eventData, transform, x, y);
}

/// Composed action handler to either scale Y or skew X
/// Needs to be wrapped with `wrapWithFixedAnchor` to be effective
/// @param {Event} eventData javascript event that is doing the transform
/// @param {Object} transform javascript object containing a series of information around the current transform
/// @param {number} x current mouse x position, canvas normalized
/// @param {number} y current mouse y position, canvas normalized
/// @return {Boolean} true if some change happened
bool scalingYOrSkewingX(
  TPointerEvent eventData,
  Transform transform,
  double x,
  double y,
) {
  return _isAltAction(eventData, transform.target)
      ? skewHandlerX(eventData, transform, x, y)
      : scalingY(eventData, transform, x, y);
}
