// Port of packages/e2e/tests/selection/selection-hit-region/index.spec.ts
// (browser app: app.dart, which holds the ported `renderRectsPadding` and
// the bodies of the `executeInBrowser` closures).
@TestOn('vm')
library;

import '../../support/e2e.dart';

void main() {
  e2eSetup('selection/selection_hit_region');

  e2eTest('Selection hit regions', (page, canvasUtil) async {
    // prepare some common functions: `renderRectsPadding` lives in app.dart

    await canvasUtil.executeInBrowser('renderGroupPadding');

    expectMatchesSnapshot(await canvasUtil.screenshot(), 'group-padding.png');

    await canvasUtil.executeInBrowser('renderTransformedGroupPadding');

    expectMatchesSnapshot(
        await canvasUtil.screenshot(), 'transformed-group-padding.png');

    await canvasUtil.executeInBrowser('renderZoomedTransformedGroupPadding');

    expectMatchesSnapshot(
        await canvasUtil.screenshot(), 'zoomed-transformed-group-padding.png');
  });
}
