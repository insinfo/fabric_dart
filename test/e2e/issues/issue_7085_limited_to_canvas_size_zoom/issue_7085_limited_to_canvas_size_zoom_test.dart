// Port of
// packages/e2e/tests/issues/7085-limited-to-canvas-size-zoom/index.spec.ts
// (browser app: app.dart).
@TestOn('vm')
library;

import '../../support/e2e.dart';

Future<void> setup(
        CanvasUtil canvasUtil, double zoom, bool limitedToCanvasSize) =>
    canvasUtil.executeInBrowser('setup', {
      'zoom': zoom,
      'limitedToCanvasSize': limitedToCanvasSize,
    });

Future<List<int>> drawStroke(E2EPage page, CanvasUtil canvasUtil) async {
  final box = (await canvasUtil.upperCanvas.boundingBox())!;
  await page.mouse.move(box.x + 40, box.y + 60);
  await page.mouse.down();
  await page.mouse.move(box.x + 340, box.y + 60, steps: 20);
  await page.mouse.move(box.x + 340, box.y + 360, steps: 20);
  await page.mouse.up();
  await canvasUtil.renderAll();
  return canvasUtil.screenshot();
}

void main() {
  e2eSetup('issues/issue_7085_limited_to_canvas_size_zoom');

  e2eTest('#7085 limitedToCanvasSize keeps the full stroke on a zoomed canvas',
      (page, canvasUtil) async {
    // reference: same zoom and gesture without limiting, nothing leaves the canvas
    await setup(canvasUtil, 0.5, false);
    expectMatchesSnapshot(
        await drawStroke(page, canvasUtil), 'limited-brush-zoomed-out.png');

    // actual: limitedToCanvasSize should not drop points inside the canvas
    await setup(canvasUtil, 0.5, true);
    expectMatchesSnapshot(
        await drawStroke(page, canvasUtil), 'limited-brush-zoomed-out.png',
        maxDiffPixelRatio: 0.002);
  });
}
