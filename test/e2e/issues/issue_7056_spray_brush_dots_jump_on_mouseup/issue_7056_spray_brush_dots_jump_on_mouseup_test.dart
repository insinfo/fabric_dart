// Port of
// packages/e2e/tests/issues/7056-spray-brush-dots-jump-on-mouseup/index.spec.ts
// (browser app: app.dart).
@TestOn('vm')
library;

import '../../support/e2e.dart';

void main() {
  e2eSetup('issues/issue_7056_spray_brush_dots_jump_on_mouseup');

  e2eTest('SprayBrush dots stay in place on mouse up (#7056)',
      (page, canvasUtil) async {
    // Plain JS, as upstream: dart2js `Random().nextDouble()` (used by
    // `getRandomInt`) calls `Math.random()`.
    await page.evaluate('''() => {
      // Keep the spray deterministic for the visual snapshot.
      let seed = 7056;
      Math.random = () => {
        seed = (seed * 1664525 + 1013904223) % 4294967296;
        return seed / 4294967296;
      };
    }''');

    final box = (await canvasUtil.upperCanvas.boundingBox())!;
    await page.mouse.move(box.x + 60, box.y + 150);
    await page.mouse.down();
    for (final (x, y) in const [
      (90, 110),
      (120, 100),
      (150, 130),
      (180, 170),
      (210, 190),
      (240, 150),
    ]) {
      await page.mouse.move(box.x + x, box.y + y);
    }
    expectMatchesSnapshot(
        await canvasUtil.screenshot(), 'spray-large-dots.png');

    await page.mouse.up();
    await canvasUtil.renderAll();
    expectMatchesSnapshot(await canvasUtil.screenshot(), 'spray-large-dots.png',
        maxDiffPixelRatio: 0.005);
  });
}
