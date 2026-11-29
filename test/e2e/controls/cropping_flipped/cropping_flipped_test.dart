// Port of packages/e2e/tests/controls/cropping-flipped/index.spec.ts
// (browser app: app.dart). Playwright sanitizes the snapshot names
// (`00_initial.png` -> `00-initial.png`); the goldens are referenced by their
// file names.
@TestOn('vm')
library;

import '../../support/e2e.dart';

void main() {
  e2eSetup('controls/cropping_flipped');

  e2eTest('cropping controls offer a full cropping ux for flipped images',
      (page, canvasUtil) async {
    final imageUtil = ObjectUtil(page, 'image');

    expectMatchesSnapshot(await canvasUtil.screenshot(), '00-initial.png');

    final center = await imageUtil.getObjectCenter();

    await page.mouse.dblclick(center.x, center.y);

    expectMatchesSnapshot(
        await canvasUtil.screenshot(), '01-cropping-controls-loaded.png');

    await step('drag the tlc control ', () async {
      final contol = await imageUtil.getObjectControlPoint('tlc');
      await page.mouse.move(contol.x, contol.y);
      await page.mouse.down();
      await page.mouse.move(contol.x + 40, contol.y + 20, steps: 20);
      await page.mouse.up();
      expectMatchesSnapshot(
          await canvasUtil.screenshot(), '02-moved-control-tlc.png');
    });

    await step('drag the brc control ', () async {
      final contol = await imageUtil.getObjectControlPoint('brc');
      await page.mouse.move(contol.x, contol.y);
      await page.mouse.down();
      await page.mouse.move(contol.x - 40, contol.y - 30, steps: 20);
      await page.mouse.up();
      expectMatchesSnapshot(
          await canvasUtil.screenshot(), '03-moved-control-brc.png');
    });

    await step('drag the bls control ', () async {
      final contol = await imageUtil.getObjectControlPoint('bls');
      await page.mouse.move(contol.x, contol.y);
      await page.mouse.down();
      await page.mouse.move(contol.x - 200, contol.y - 200, steps: 20);
      await page.mouse.up();
      expectMatchesSnapshot(
          await canvasUtil.screenshot(), '04-moved-control-bls.png');
    });

    await step('drag the tls control ', () async {
      final contol = await imageUtil.getObjectControlPoint('tls');
      await page.mouse.move(contol.x, contol.y);
      await page.mouse.down();
      await page.mouse.move(contol.x + 200, contol.y - 100, steps: 20);
      await page.mouse.up();
      expectMatchesSnapshot(
          await canvasUtil.screenshot(), '05-moved-control-tls.png');
    });

    await step('drag the bls control ', () async {
      final contol = await imageUtil.getObjectControlPoint('bls');
      await page.mouse.move(contol.x, contol.y);
      await page.mouse.down();
      await page.mouse.move(contol.x + 200, contol.y - 30, steps: 20);
      await page.mouse.up();
      expectMatchesSnapshot(
          await canvasUtil.screenshot(), '05-moved-control-bls.png');
    });
  });
}
