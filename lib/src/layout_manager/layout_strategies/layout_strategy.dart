// Port of fabric.js `src/LayoutManager/LayoutStrategies/LayoutStrategy.ts`.

import '../../point.dart';
import '../../shapes/object/fabric_object.dart';
import '../../util/misc/bounding_box_from_points.dart';
import '../constants.dart';
import '../types.dart';
import 'utils.dart';

/// Exposes a main public method {@link calcLayoutResult} that is used by the `LayoutManager` to perform layout.
/// Returning `undefined` signals the `LayoutManager` to skip the layout.
///
/// In charge of calculating the bounding box of the passed objects.
abstract class LayoutStrategy {
  /// override by subclass for persistence (TS does not support `static abstract`)
  static const String classType = 'strategy';

  /// TS: `(this.constructor as typeof LayoutStrategy).type`
  String get constructorType => LayoutStrategy.classType;

  /// Used by the `LayoutManager` to perform layout
  /// @TODO/fix: if this method is calcResult, should calc unconditionally.
  /// the condition to not calc should be evaluated by the layoutManager.
  /// @returns layout result **OR** `undefined` to skip layout
  LayoutStrategyResult? calcLayoutResult(
    StrictLayoutContext context,
    List<FabricObject> objects,
  ) {
    if (shouldPerformLayout(context)) {
      return calcBoundingBox(objects, context);
    }
    return null;
  }

  bool shouldPerformLayout(StrictLayoutContext context) {
    final type = context.type,
        prevStrategy = context.prevStrategy,
        strategy = context.strategy;
    return type == LAYOUT_TYPE_INITIALIZATION ||
        type == LAYOUT_TYPE_IMPERATIVE ||
        (prevStrategy != null && !identical(strategy, prevStrategy));
  }

  bool shouldLayoutClipPath(StrictLayoutContext context) {
    final clipPath = context.target.clipPath;
    return context.type != LAYOUT_TYPE_INITIALIZATION &&
        clipPath != null &&
        !clipPath.absolutePositioned;
  }

  /// [result] only `center` and `size` are relevant
  /// (TS: `Pick<LayoutStrategyResult, 'center' | 'size'>`).
  Point getInitialSize(
    StrictLayoutContext context,
    LayoutStrategyResult result,
  ) {
    return result.size;
  }

  /// Override this method to customize layout.
  LayoutStrategyResult? calcBoundingBox(
    List<FabricObject> objects,
    StrictLayoutContext context,
  ) {
    final type = context.type, target = context.target;
    if (type == LAYOUT_TYPE_IMPERATIVE && context.overrides != null) {
      return context.overrides;
    }
    if (objects.isEmpty) {
      return null;
    }
    final bbox = makeBoundingBoxFromPoints(
      objects
          .map((object) => getObjectBounds(target, object))
          .fold<List<Point>>(<Point>[], (coords, curr) => coords..addAll(curr)),
    );
    final bboxSize = Point(bbox.width, bbox.height);
    final bboxLeftTop = Point(bbox.left, bbox.top);
    final bboxCenter = bboxLeftTop.add(bboxSize.scalarDivide(2));

    if (type == LAYOUT_TYPE_INITIALIZATION) {
      final actualSize = getInitialSize(
        context,
        LayoutStrategyResult(size: bboxSize, center: bboxCenter),
      );
      return LayoutStrategyResult(
        // in `initialization` we do not account for target's transformation matrix
        center: bboxCenter,
        // TODO: investigate if this is still necessary
        relativeCorrection: Point(0, 0),
        size: actualSize,
      );
    } else {
      //  we send `relativeCenter` up to group's containing plane
      final center = bboxCenter.transform(target.calcOwnMatrix());
      return LayoutStrategyResult(
        center: center,
        size: bboxSize,
      );
    }
  }
}
