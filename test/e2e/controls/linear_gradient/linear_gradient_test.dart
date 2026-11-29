// Port of packages/e2e/tests/controls/linear-gradient/index.spec.ts (browser
// app: app.dart). Playwright sanitizes the snapshot names (`00_initial.png` ->
// `00-initial.png`); the goldens are referenced by their file names.
@TestOn('vm')
library;

import '../../support/e2e.dart';

void main() {
  e2eSetup('controls/linear_gradient');

  e2eTest('linear gradient controls offer a gradient manipulation ux',
      (page, canvasUtil) async {
    final rectUtil = ObjectUtil(page, 'rect');
    final rect2Util = ObjectUtil(page, 'rect2');

    expectMatchesSnapshot(await canvasUtil.screenshot(), '00-initial.png');

    await step('rect - drag the lgp_1 control', () async {
      final contol = await rectUtil.getObjectControlPoint('lgp_1');
      await page.mouse.move(contol.x, contol.y);
      await page.mouse.down();
      await page.mouse.move(contol.x + 10, contol.y - 75, steps: 20);
      await page.mouse.up();
      expectMatchesSnapshot(
          await canvasUtil.screenshot(), '01-moved-control-lgp-1.png');
    });

    await step('rect - drag the lgp_2 control', () async {
      final contol = await rectUtil.getObjectControlPoint('lgp_2');
      await page.mouse.move(contol.x, contol.y);
      await page.mouse.down();
      await page.mouse.move(contol.x - 10, contol.y + 75, steps: 20);
      await page.mouse.up();
      expectMatchesSnapshot(
          await canvasUtil.screenshot(), '02-moved-control-lgp-2.png');
    });

    await step('rect - drag the lgo_2 control', () async {
      final contol = await rectUtil.getObjectControlPoint('lgo_2');
      await page.mouse.move(contol.x, contol.y);
      await page.mouse.down();
      await page.mouse.move(contol.x + 60, contol.y, steps: 20);
      await page.mouse.up();
      expectMatchesSnapshot(
          await canvasUtil.screenshot(), '03-moved-control-lgo-2.png');
    });

    await step('select rect 2', () async {
      final center = await rect2Util.getObjectCenter();
      await page.mouse.move(center.x, center.y);
      await page.mouse.down();
      await page.mouse.up();
      expectMatchesSnapshot(
          await canvasUtil.screenshot(), '04-selected-rect-2.png');
    });

    await step('rect2 - drag the lgp_1 control', () async {
      final contol = await rect2Util.getObjectControlPoint('lgp_1');
      await page.mouse.move(contol.x, contol.y);
      await page.mouse.down();
      await page.mouse.move(contol.x + 10, contol.y - 75, steps: 20);
      await page.mouse.up();
      expectMatchesSnapshot(
          await canvasUtil.screenshot(), '05-moved-control-lgp-1.png');
    });

    await step('rect2 - drag the lgp_2 control', () async {
      final contol = await rect2Util.getObjectControlPoint('lgp_2');
      await page.mouse.move(contol.x, contol.y);
      await page.mouse.down();
      await page.mouse.move(contol.x - 10, contol.y + 75, steps: 20);
      await page.mouse.up();
      expectMatchesSnapshot(
          await canvasUtil.screenshot(), '06-moved-control-lgp-2.png');
    });

    await step('drag the lgo_2 control', () async {
      final contol = await rect2Util.getObjectControlPoint('lgo_2');
      await page.mouse.move(contol.x, contol.y);
      await page.mouse.down();
      await page.mouse.move(contol.x + 60, contol.y, steps: 20);
      await page.mouse.up();
      expectMatchesSnapshot(
          await canvasUtil.screenshot(), '07-moved-control-lgo-2.png');
    });
  });
}
