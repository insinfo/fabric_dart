// Port of fabric.js `src/controls/drag.ts`.

import '../constants.dart';
import '../event_type_defs.dart';
import 'fire_event.dart';
import 'util.dart';

/// Action handler
/// @private
/// @param {Event} eventData javascript event that is doing the transform
/// @param {Object} transform javascript object containing a series of information around the current transform
/// @param {number} x current mouse x position, canvas normalized
/// @param {number} y current mouse y position, canvas normalized
/// @return {Boolean} true if the translation occurred
bool dragHandler(
  TPointerEvent eventData,
  Transform transform,
  double x,
  double y,
) {
  final target = transform.target,
      offsetX = transform.offsetX,
      offsetY = transform.offsetY,
      newLeft = x - offsetX,
      newTop = y - offsetY,
      moveX = !isLocked(target, 'lockMovementX') && target.left != newLeft,
      moveY = !isLocked(target, 'lockMovementY') && target.top != newTop;
  if (moveX) target.set(LEFT, newLeft);
  if (moveY) target.set(TOP, newTop);
  if (moveX || moveY) {
    fireEvent(MOVING, commonEventInfo(eventData, transform, x, y));
  }
  return moveX || moveY;
}
