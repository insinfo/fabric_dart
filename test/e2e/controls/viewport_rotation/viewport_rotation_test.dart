// Port of packages/e2e/tests/controls/viewport-rotation/index.spec.ts
// (browser app: app.dart).
@TestOn('vm')
library;

import '../../support/e2e.dart';

void main() {
  e2eSetup('controls/viewport_rotation');

  e2eTest('controls follow the object under a rotated viewport transform',
      (page, canvasUtil) async {
    await canvasUtil.executeInBrowser('rotateViewport');

    expectMatchesSnapshot(
        await canvasUtil.screenshot(), 'viewport-rotation-controls.png');
  });

  e2eTest(
      'controls follow the object under a rotated non-uniform viewport scale',
      (page, canvasUtil) async {
    await canvasUtil.executeInBrowser('rotateNonUniformViewport');

    expectMatchesSnapshot(await canvasUtil.screenshot(),
        'viewport-nonuniform-scale-controls.png');
  });
}
