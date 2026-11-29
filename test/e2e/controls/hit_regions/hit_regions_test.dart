// Port of packages/e2e/tests/controls/hit-regions/index.spec.ts (browser app:
// app.dart, which holds the body of the `executeInBrowser` closure).
// `toMatchSnapshot()` without a name uses Playwright's `<title>-1.png`.
@TestOn('vm')
library;

import '../../support/e2e.dart';

void main() {
  e2eSetup('controls/hit_regions');

  e2eTest('Control hit regions', (page, canvasUtil) async {
    await canvasUtil.executeInBrowser('renderControlHitRegions');
    expectMatchesSnapshot(
        await canvasUtil.screenshot(), 'Control-hit-regions-1.png');
  });
}
