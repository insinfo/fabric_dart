// Port of packages/e2e/tests/selection/multi-selection-in-groups/index.spec.ts
// (browser app: app.dart).
@TestOn('vm')
library;

import 'dart:math' as math;

import '../../support/e2e.dart';

void main() {
  e2eSetup('selection/multi_selection_in_groups');

  e2eTest('Activeselection across interactive groups',
      (page, canvasUtil) async {
    final circle1Util = ObjectUtil(page, 'circle1');
    final circle2Util = ObjectUtil(page, 'circle2');
    final circle3Util = ObjectUtil(page, 'circle3');
    final circle4Util = ObjectUtil(page, 'circle4');
    expectMatchesSnapshot(await canvasUtil.screenshot(), 'initial-layout.png');
    await canvasUtil.makeActiveSelectionWith([
      circle1Util,
      circle2Util,
      circle3Util,
      circle4Util,
    ]);
    expectMatchesSnapshot(await canvasUtil.screenshot(),
        'initial-layout-with-activeSelection.png');
    final center = await circle1Util.getObjectCenter();
    final x = center.x, y = center.y;
    await canvasUtil.clickAndDrag(
        math.Point(x, y), math.Point(30, y + 100), 80);
    expectMatchesSnapshot(
        await canvasUtil.screenshot(), 'after-moving-objects.png');
  });
}
