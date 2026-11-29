// Port of packages/e2e/tests/guidelines/align-between-objects/index.spec.ts
// (browser app: app.dart). Playwright sanitizes the snapshot names
// (`snapping happened.png` -> `snapping-happened.png`); the goldens are
// referenced by their file names.
@TestOn('vm')
library;

import '../../support/e2e.dart';

void main() {
  e2eSetup('guidelines/align_between_objects');

  e2eTest('Snapping and guideline render', (page, canvasUtil) async {
    final rect1Util = ObjectUtil(page, 'rect1');

    await step('drag rect1 till snapping happen', () async {
      final rect1Pos = await rect1Util.getObjectCenter();
      await page.mouse.move(rect1Pos.x, rect1Pos.y);
      await page.mouse.down();
      await page.mouse.move(rect1Pos.x + 70, rect1Pos.y, steps: 40);
      expectMatchesSnapshot(
          await canvasUtil.screenshot(), 'snapping-happened.png');
      await page.mouse.move(rect1Pos.x + 70, rect1Pos.y + 70, steps: 40);
      expectMatchesSnapshot(
          await canvasUtil.screenshot(), 'moved-down-but-still-snapping.png');
      await page.mouse.move(rect1Pos.x + 290, rect1Pos.y + 70, steps: 40);
      expectMatchesSnapshot(
          await canvasUtil.screenshot(), 'snapping-is-finally-free.png');
    });
  });
}
