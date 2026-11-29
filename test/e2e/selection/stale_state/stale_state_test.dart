// Port of packages/e2e/tests/selection/stale-state/index.spec.ts
// (browser app: app.dart).
@TestOn('vm')
library;

import '../../support/e2e.dart';

final tests = <({
  String name,
  Future<void> Function(E2EPage page, CanvasUtil canvasUtil) step,
})>[
  (
    name: 'selection stale state #9087',
    step: (page, canvasUtil) => step('deselect', () async {
          await page.mouse.move(20, 20);
          await page.mouse.down();
          await page.mouse.up();
        }),
  ),
  (
    name: 'replacing selection',
    step: (page, canvasUtil) => step('replace selection',
        () => canvasUtil.executeInBrowser('replaceSelection')),
  ),
];

void main() {
  e2eSetup('selection/stale_state');

  for (final t in tests) {
    e2eTest(t.name, (page, canvasUtil) async {
      await step('select', () async {
        await page.mouse.move(20, 20);
        await page.mouse.down();
        await page.mouse.move(600, 600, steps: 20);
        await page.mouse.up();
      });
      await step('rotate', () async {
        await page.mouse.move(400, 150);
        await page.mouse.down();
        await page.mouse.move(570, 150, steps: 20);
        await page.mouse.up();
      });
      await t.step(page, canvasUtil);
      await step('select', () async {
        await page.mouse.move(20, 20);
        await page.mouse.down();
        await page.mouse.move(600, 600, steps: 20);
        await page.mouse.up();
      });
      expectMatchesSnapshot(
          await canvasUtil.screenshot(), 'selection-stale-state.png');
    });
  }
}
