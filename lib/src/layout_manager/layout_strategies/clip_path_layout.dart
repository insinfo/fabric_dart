// Port of fabric.js `src/LayoutManager/LayoutStrategies/ClipPathLayout.ts`.

import '../../constants.dart';
import '../../point.dart';
import '../../shapes/object/fabric_object.dart';
import '../../util/misc/bounding_box_from_points.dart';
import '../../util/misc/plane_change.dart';
import '../types.dart';
import 'layout_strategy.dart';
import 'utils.dart';

/// Layout will adjust the bounding box to match the clip path bounding box.
class ClipPathLayout extends LayoutStrategy {
  ClipPathLayout();

  static const String classType = 'clip-path';

  @override
  String get constructorType => ClipPathLayout.classType;

  @override
  bool shouldPerformLayout(StrictLayoutContext context) {
    return context.target.clipPath != null &&
        super.shouldPerformLayout(context);
  }

  @override
  bool shouldLayoutClipPath(StrictLayoutContext context) {
    return false;
  }

  @override
  LayoutStrategyResult? calcLayoutResult(
    StrictLayoutContext context,
    List<FabricObject> objects,
  ) {
    final target = context.target;
    final clipPath = target.clipPath, group = target.group;
    if (clipPath == null || !shouldPerformLayout(context)) {
      return null;
    }
    // TODO: remove stroke calculation from this case
    final bbox = makeBoundingBoxFromPoints(
      getObjectBounds(target, clipPath),
    );
    final size = Point(bbox.width, bbox.height);
    if (clipPath.absolutePositioned) {
      //  we want the center point to exist in group's containing plane
      final clipPathCenter = sendPointToPlane(
        clipPath.getRelativeCenterPoint(),
        iMatrix,
        group != null ? group.calcTransformMatrix() : iMatrix,
      );
      return LayoutStrategyResult(
        center: clipPathCenter,
        size: size,
      );
    } else {
      //  we want the center point to exist in group's containing plane, so we send it upwards
      final clipPathCenter = clipPath
          .getRelativeCenterPoint()
          .transform(target.calcOwnMatrix(), true);
      if (shouldPerformLayout(context)) {
        // the clip path is positioned relative to the group's center which is affected by the bbox
        // so we first calculate the bbox
        final bboxResult = calcBoundingBox(objects, context);
        final center = bboxResult?.center ?? Point(),
            correction = bboxResult?.correction ?? Point();
        return LayoutStrategyResult(
          center: center.add(clipPathCenter),
          correction: correction.subtract(clipPathCenter),
          size: size,
        );
      } else {
        return LayoutStrategyResult(
          center: target.getRelativeCenterPoint().add(clipPathCenter),
          size: size,
        );
      }
    }
  }
}
