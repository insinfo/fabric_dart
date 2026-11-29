// Port of packages/e2e/tests/selection/drag-selection-style/index.spec.ts
// (browser app: app.dart).
@TestOn('vm')
library;

import '../../support/e2e.dart';

/// Draws a free drawing stroke with the given brush dash array,
/// then leaves drawing mode.
Future<void> freeDraw(
  E2EPage page,
  CanvasUtil canvasUtil,
  List<num>? strokeDashArray,
) async {
  await canvasUtil.executeInBrowser(
      'startFreeDrawing', {'strokeDashArray': strokeDashArray});
  final box = (await canvasUtil.upperCanvas.boundingBox())!;
  await page.mouse.move(box.x + 30, box.y + 30);
  await page.mouse.down();
  await page.mouse.move(box.x + 270, box.y + 50, steps: 10);
  await page.mouse.up();
  await canvasUtil.executeInBrowser('stopFreeDrawing');
}

/// Drags a selection rectangle on empty canvas and screenshots it
/// while the mouse is still pressed, then releases the mouse.
Future<List<int>> screenshotDragSelection(
    E2EPage page, CanvasUtil canvasUtil) async {
  final box = (await canvasUtil.upperCanvas.boundingBox())!;
  await page.mouse.move(box.x + 50, box.y + 90);
  await page.mouse.down();
  await page.mouse.move(box.x + 250, box.y + 270, steps: 10);
  final image = await canvasUtil.screenshot();
  await page.mouse.up();
  return image;
}

void main() {
  e2eSetup('selection/drag_selection_style');

  // https://github.com/fabricjs/fabric.js/issues/7732
  e2eTest('drag selection stays solid after drawing with a dashed brush',
      (page, canvasUtil) async {
    // reference: drag selection before any free drawing happened
    expectMatchesSnapshot(
        await screenshotDragSelection(page, canvasUtil), 'solid-selection.png');

    // actual: same drag selection after drawing with a dashed brush
    await freeDraw(page, canvasUtil, [20, 20]);
    expectMatchesSnapshot(
        await screenshotDragSelection(page, canvasUtil), 'solid-selection.png',
        maxDiffPixelRatio: 0.005);
  });

  e2eTest(
      'drag selection keeps its own dash pattern after drawing with a dashed brush',
      (page, canvasUtil) async {
    await canvasUtil.executeInBrowser('setSelectionDashArray', {
      'selectionDashArray': [7, 5],
    });
    final beforeDrawing = await screenshotDragSelection(page, canvasUtil);

    await freeDraw(page, canvasUtil, [20, 20]);

    expectSameBytes(
        await screenshotDragSelection(page, canvasUtil), beforeDrawing);
  });

  // https://github.com/fabricjs/fabric.js/issues/9123
  e2eTest('drag selection smaller than its border draws no border',
      (page, canvasUtil) async {
    final blank = await canvasUtil.screenshot();
    final box = (await canvasUtil.upperCanvas.boundingBox())!;
    await page.mouse.move(box.x + 150, box.y + 150);
    await page.mouse.down();
    // a click that fires a mousemove without moving
    await page.mouse.move(box.x + 150, box.y + 150, steps: 5);
    expectSameBytes(await canvasUtil.screenshot(), blank);
    // pointer jitter, thinner than the 4px border
    await page.mouse.move(box.x + 152, box.y + 153);
    expectSameBytes(await canvasUtil.screenshot(), blank);
    // one axis exactly the border width still draws
    await page.mouse.move(box.x + 154, box.y + 160);
    expectSameBytes(await canvasUtil.screenshot(), blank, equal: false);
    await page.mouse.up();
  });
}
