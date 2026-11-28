// Port of fabric.js `src/LayoutManager/LayoutStrategies/FitContentLayout.ts`.

import '../types.dart';
import 'layout_strategy.dart';

/// Layout will adjust the bounding box to fit target's objects.
class FitContentLayout extends LayoutStrategy {
  FitContentLayout();

  static const String classType = 'fit-content';

  @override
  String get constructorType => FitContentLayout.classType;

  /// @override layout on all triggers
  /// Override at will
  @override
  bool shouldPerformLayout(StrictLayoutContext context) {
    return true;
  }
}
