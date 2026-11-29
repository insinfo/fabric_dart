// Port of
// packages/e2e/tests/selection/multi-selection-by-dragging/index.spec.ts
// (browser app: app.dart).
@TestOn('vm')
library;

import '../../support/e2e.dart';

void main() {
  e2eSetup('selection/multi_selection_by_dragging');

  e2eTest('Activeselection with mouse drag with origin non defaults',
      (page, canvasUtil) async {
    final rect1Util = ObjectUtil(page, 'rect1');
    final rect2Util = ObjectUtil(page, 'rect2');
    expectMatchesSnapshot(await canvasUtil.screenshot(), 'initial-layout.png');
    await canvasUtil.makeActiveSelectionByDragging([rect1Util, rect2Util]);
    expectMatchesSnapshot(
        await canvasUtil.screenshot(), 'after-multiselection.png');
  });
}
