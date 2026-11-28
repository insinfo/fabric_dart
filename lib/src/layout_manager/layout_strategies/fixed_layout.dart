// Port of fabric.js `src/LayoutManager/LayoutStrategies/FixedLayout.ts`.

import '../../point.dart';
import '../types.dart';
import 'layout_strategy.dart';

/// Layout will keep target's initial size.
class FixedLayout extends LayoutStrategy {
  FixedLayout();

  static const String classType = 'fixed';

  @override
  String get constructorType => FixedLayout.classType;

  /// @override respect target's initial size
  @override
  Point getInitialSize(
    StrictLayoutContext context,
    LayoutStrategyResult result,
  ) {
    final target = context.target, size = result.size;
    return Point(
      target.width == 0 || target.width.isNaN ? size.x : target.width,
      target.height == 0 || target.height.isNaN ? size.y : target.height,
    );
  }
}
