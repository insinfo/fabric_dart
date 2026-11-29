// Port of packages/e2e/tests/controls/edge-resize/index.spec.ts (browser app:
// app.dart). Playwright sanitizes the snapshot names (`00_initial.png` ->
// `00-initial.png`); the goldens are referenced by their file names.
@TestOn('vm')
library;

import '../../support/e2e.dart';

void main() {
  e2eSetup('controls/edge_resize');

  e2eTest('edge resize controls render and function correctly',
      (page, canvasUtil) async {
    final imageUtil = ObjectUtil(page, 'image');

    await step('initial state with edge controls', () async {
      expectMatchesSnapshot(await canvasUtil.screenshot(), '00-initial.png');
    });

    await step('drag right edge inward (resize within crop bounds)', () async {
      final control = await imageUtil.getObjectControlPoint('mr');
      await page.mouse.move(control.x, control.y);
      await page.mouse.down();
      await page.mouse.move(control.x - 30, control.y, steps: 10);
      await page.mouse.up();
      expectMatchesSnapshot(
          await canvasUtil.screenshot(), '01-resize-right-inward.png');
    });

    await step('drag left edge inward (resize within crop bounds)', () async {
      final control = await imageUtil.getObjectControlPoint('ml');
      await page.mouse.move(control.x, control.y);
      await page.mouse.down();
      await page.mouse.move(control.x + 30, control.y, steps: 10);
      await page.mouse.up();
      expectMatchesSnapshot(
          await canvasUtil.screenshot(), '02-resize-left-inward.png');
    });

    await step('drag top edge inward (resize within crop bounds)', () async {
      final control = await imageUtil.getObjectControlPoint('mt');
      await page.mouse.move(control.x, control.y);
      await page.mouse.down();
      await page.mouse.move(control.x, control.y + 30, steps: 10);
      await page.mouse.up();
      expectMatchesSnapshot(
          await canvasUtil.screenshot(), '03-resize-top-inward.png');
    });

    await step('drag bottom edge inward (resize within crop bounds)', () async {
      final control = await imageUtil.getObjectControlPoint('mb');
      await page.mouse.move(control.x, control.y);
      await page.mouse.down();
      await page.mouse.move(control.x, control.y - 30, steps: 10);
      await page.mouse.up();
      expectMatchesSnapshot(
          await canvasUtil.screenshot(), '04-resize-bottom-inward.png');
    });

    await step('drag right edge outward (uniform scale when crop exhausted)',
        () async {
      final control = await imageUtil.getObjectControlPoint('mr');
      await page.mouse.move(control.x, control.y);
      await page.mouse.down();
      await page.mouse.move(control.x + 80, control.y, steps: 10);
      await page.mouse.up();
      expectMatchesSnapshot(
          await canvasUtil.screenshot(), '05-scale-right-outward.png');
    });
  });
}
