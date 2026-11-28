// Port of fabric.js `src/LayoutManager/LayoutStrategies/utils.ts`.

import '../../constants.dart';
import '../../point.dart';
import '../../shapes/group.dart';
import '../../shapes/object/fabric_object.dart';
import '../../typedefs.dart';
import '../../util/misc/matrix.dart';
import '../../util/misc/object_transforms.dart';
import '../../util/misc/plane_change.dart';

/// @returns 2 points, the tl and br corners of the non rotated bounding box of an object
/// in the {@link group} plane, taking into account objects that {@link group} is their parent
/// but also belong to the active selection.
List<Point> getObjectBounds(
  Group destinationGroup,
  FabricObject object,
) {
  final strokeUniform = object.strokeUniform,
      strokeWidth = object.strokeWidth,
      width = object.width,
      height = object.height,
      currentGroup = object.group;
  final TMat2D? t = currentGroup != null && currentGroup != destinationGroup
      ? calcPlaneChangeMatrix(
          currentGroup.calcTransformMatrix(),
          destinationGroup.calcTransformMatrix(),
        )
      : null;
  final objectCenter = t != null
      ? object.getRelativeCenterPoint().transform(t)
      : object.getRelativeCenterPoint();
  final accountForStroke = !object.isStrokeAccountedForInDimensions();
  final strokeUniformVector = strokeUniform && accountForStroke
      ? sendVectorToPlane(
          Point(strokeWidth, strokeWidth),
          iMatrix,
          destinationGroup.calcTransformMatrix(),
        )
      : ZERO;
  final scalingStrokeWidth =
      !strokeUniform && accountForStroke ? strokeWidth : 0;
  final sizeVector = sizeAfterTransform(
    width + scalingStrokeWidth,
    height + scalingStrokeWidth,
    multiplyTransformMatrixArray([t, object.calcOwnMatrix()], true),
  ).add(strokeUniformVector).scalarDivide(2);
  return [objectCenter.subtract(sizeVector), objectCenter.add(sizeVector)];
}
