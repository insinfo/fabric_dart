// Port of packages/e2e/tests/controls/polygon-controls/index.spec.ts
// (browser app: app.dart).
@TestOn('vm')
library;

import '../../support/e2e.dart';

// Playwright sanitizes snapshot names (`moved_controls_p2` → `moved-controls-p2`);
// the golden files carry the sanitized name.
String toSnapshotName(String name, bool exact) =>
    '${name.replaceAll('_', '-')}${exact ? '-exact' : ''}.png';

void main() {
  e2eSetup('controls/polygon_controls');

  for (final exact in [true, false]) {
    e2eTest('polygon controls can modify polygon - exactBoundingBox $exact',
        (page, canvasUtil) async {
      final starUtil = ObjectUtil(page, 'star');

      if (exact) {
        await starUtil.executeInBrowser('setExactBoundingBox');
      }

      expectMatchesSnapshot(
          await canvasUtil.screenshot(), toSnapshotName('initial', exact));

      await step('drag the p2 control', () async {
        final p2ControlPoint = await starUtil.getObjectControlPoint('p2');
        await page.mouse.move(p2ControlPoint.x, p2ControlPoint.y);
        await page.mouse.down();
        await page.mouse
            .move(p2ControlPoint.x + 300, p2ControlPoint.y + 100, steps: 40);
        await page.mouse.up();
        expectMatchesSnapshot(await canvasUtil.screenshot(),
            toSnapshotName('moved_controls_p2', exact));
      });

      await step('drag in the opposite direction', () async {
        final p4ControlPoint = await starUtil.getObjectControlPoint('p4');
        await page.mouse.move(p4ControlPoint.x, p4ControlPoint.y);
        await page.mouse.down();
        await page.mouse
            .move(p4ControlPoint.x - 300, p4ControlPoint.y - 100, steps: 40);
        await page.mouse.up();
        expectMatchesSnapshot(await canvasUtil.screenshot(),
            toSnapshotName('moved_controls_p4', exact));
      });
    });
  }
}
