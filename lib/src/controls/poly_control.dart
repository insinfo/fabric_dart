// Port of fabric.js `src/controls/polyControl.ts`.

import '../constants.dart';
import '../event_type_defs.dart';
import '../point.dart';
import '../shapes/object/fabric_object.dart';
import '../shapes/polyline.dart';
import '../typedefs.dart';
import '../util/misc/matrix.dart';
import '../util/misc/plane_change.dart';
import 'control.dart';
import 'wrap_with_fire_event.dart';

// ignore_for_file: constant_identifier_names

const TModificationEvents _ACTION_NAME = MODIFY_POLY;

/// TS: `Transform & { pointIndex: number }` (uses [Transform.pointIndex]).
typedef TTransformAnchor = Transform;

/// This function locates the controls.
/// It'll be used both for drawing and for interaction.
ControlPositionHandler createPolyPositionHandler(int pointIndex) {
  return (Point dim, TMat2D finalMatrix, FabricObject polyObject,
      Control currentControl) {
    final poly = polyObject as Polyline;
    final points = poly.points, pathOffset = poly.pathOffset;
    return Point(points[pointIndex].x, points[pointIndex].y)
        .subtract(pathOffset)
        .transform(
          multiplyTransformMatrices(
            poly.getViewportTransform(),
            poly.calcTransformMatrix(),
          ),
        );
  };
}

/// This function defines what the control does.
/// It'll be called on every mouse move after a control has been clicked and is being dragged.
/// The function receives as argument the mouse event, the current transform object
/// and the current position in canvas coordinate `transform.target` is a reference to the
/// current object being transformed.
bool polyActionHandler(
  TPointerEvent eventData,
  TTransformAnchor transform,
  double x,
  double y,
) {
  final target = transform.target, pointIndex = transform.pointIndex!;
  final poly = target as Polyline;
  final mouseLocalPosition = sendPointToPlane(
    Point(x, y),
    iMatrix,
    poly.calcOwnMatrix(),
  );

  poly.points[pointIndex] = mouseLocalPosition.add(poly.pathOffset);
  poly.setDimensions();
  poly.set('dirty', true);
  return true;
}

/// Keep the polygon in the same position when we change its `width`/`height`/`top`/`left`.
TransformActionHandler factoryPolyActionHandler(
  int pointIndex,
  TransformActionHandler fn,
) {
  return (TPointerEvent eventData, Transform transform, double x, double y) {
    final poly = transform.target as Polyline;
    final anchorXY =
        poly.points[(pointIndex > 0 ? pointIndex : poly.points.length) - 1];
    final anchorPoint = Point(anchorXY.x, anchorXY.y),
        anchorPointInParentPlane = anchorPoint
            .subtract(poly.pathOffset)
            .transform(poly.calcOwnMatrix()),
        actionPerformed = fn(
            eventData, Transform.from(transform)..pointIndex = pointIndex, x, y);

    final newAnchorPointInParentPlane = anchorPoint
        .subtract(poly.pathOffset)
        .transform(poly.calcOwnMatrix());

    final diff = newAnchorPointInParentPlane.subtract(anchorPointInParentPlane);
    poly.left -= diff.x;
    poly.top -= diff.y;

    return actionPerformed;
  };
}

TransformActionHandler createPolyActionHandler(int pointIndex) =>
    wrapWithFireEvent(
      _ACTION_NAME,
      factoryPolyActionHandler(pointIndex, polyActionHandler),
    );

/// TS overloads `createPolyControls(poly: Polyline, options?)` and
/// `createPolyControls(numOfControls: number, options?)`: [arg0] is a
/// [Polyline] or an `int`.
Map<String, Control> createPolyControls(
  Object arg0, [
  Map<String, dynamic>? options,
]) {
  options ??= <String, dynamic>{};
  final controls = <String, Control>{};
  final count = arg0 is num ? arg0.toInt() : (arg0 as Polyline).points.length;
  for (var idx = 0; idx < count; idx++) {
    controls['p$idx'] = Control({
      'actionName': _ACTION_NAME,
      'positionHandler': createPolyPositionHandler(idx),
      'actionHandler': createPolyActionHandler(idx),
      ...options,
    });
  }
  return controls;
}
