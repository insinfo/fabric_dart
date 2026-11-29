// Port of packages/e2e/tests/controls/path-controls/index.spec.ts (browser
// app: app.dart). Playwright sanitizes the snapshot names
// (`moved_control_c_0_M_br.png` -> `moved-control-c-0-M-br.png`); the goldens
// are referenced by their file names.
@TestOn('vm')
library;

import '../../support/e2e.dart';

void main() {
  e2eSetup('controls/path_controls');

  e2eTest('path controls can modify path', (page, canvasUtil) async {
    final pathUtil = ObjectUtil(page, 'testPath');

    expectMatchesSnapshot(await canvasUtil.screenshot(), 'initial.png');

    for (final contolKey in [
      'c_0_M',
      'c_1_L',
      'c_2_C',
      'c_2_C_CP_1',
      'c_2_C_CP_2',
      'c_3_Q',
      'c_3_Q_CP_1',
    ]) {
      final snapshotKey = contolKey.replaceAll('_', '-');
      await step('drag the point control $contolKey', () async {
        final contol = await pathUtil.getObjectControlPoint(contolKey);
        await page.mouse.move(contol.x, contol.y);
        await page.mouse.down();
        await page.mouse.move(contol.x + 40, contol.y + 20, steps: 20);
        await page.mouse.up();
        expectMatchesSnapshot(
            await canvasUtil.screenshot(), 'moved-control-$snapshotKey-br.png');
      });

      await step('drag the point control $contolKey in the opposite direction',
          () async {
        final contol = await pathUtil.getObjectControlPoint(contolKey);
        await page.mouse.move(contol.x, contol.y);
        await page.mouse.down();
        await page.mouse.move(contol.x + 73, contol.y - 60, steps: 20);
        await page.mouse.up();
        expectMatchesSnapshot(
            await canvasUtil.screenshot(), 'moved-control-$snapshotKey-tl.png');
      });
    }
  });
}
