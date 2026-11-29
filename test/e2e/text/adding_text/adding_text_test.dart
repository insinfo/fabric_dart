// Port of packages/e2e/tests/text/adding-text/index.spec.ts
// (browser app: app.dart).
@TestOn('vm')
library;

import 'dart:math' as math;

import '../../support/e2e.dart';

// TS `test.describe.configure({ mode: 'serial' })`: dart test already runs
// the tests of a file in order.
Future<void> body(
    E2EPage page, CanvasUtil canvasUtil, bool splitByGrapheme) async {
  // TS `context.grantPermissions(['clipboard-read', 'clipboard-write'])`:
  // only needed by the async Clipboard API; the Control+C/V shortcuts below
  // use the native copy/paste of the hidden textarea.
  final textBoxutil = TextUtil(page, 'text');
  const delay = Duration(milliseconds: 200);
  await step('initial render', () async {
    await textBoxutil.executeInBrowser(
        'setSplitByGrapheme', {'splitByGrapheme': splitByGrapheme});
    await textBoxutil.executeInBrowser(
        'positionAtOrigin', {'splitByGrapheme': splitByGrapheme});
    expectMatchesSnapshot(await canvasUtil.screenshot(),
        '1-initial-splitByGrapheme-$splitByGrapheme.png');
  });
  await step('adding some lines with enterKey', () async {
    final clickPoint = await textBoxutil.getCanvasCursorPositionAt(20);

    await canvasUtil.click(position: clickPoint, delay: delay);
    await canvasUtil.click(position: clickPoint, delay: delay);

    await page.mouse.down();
    await page.mouse.move(clickPoint.x + 100, clickPoint.y, steps: 15);
    await page.mouse.up();
    await canvasUtil.ctrlC();
    await canvasUtil.click(position: clickPoint, delay: delay);
    await canvasUtil.press('Enter');
    await canvasUtil.press('Enter');
    await canvasUtil.press('Enter');
    await canvasUtil.press('Enter');
    await textBoxutil.executeInBrowser(
        'positionAtOrigin', {'splitByGrapheme': splitByGrapheme});

    expectMatchesSnapshot(await canvasUtil.screenshot(),
        '2-before-deleting-$splitByGrapheme.png');
  });
  await step('deleting some of the added lines', () async {
    // continuos line deletion are a part of the test,
    // an old bug was shifting style and then deleting it all at once
    await canvasUtil.press('Backspace');
    await canvasUtil.press('Backspace');
    await textBoxutil.executeInBrowser(
        'positionAtOrigin', {'splitByGrapheme': splitByGrapheme});
    expectMatchesSnapshot(
        await canvasUtil.screenshot(), '3-after-deleting-$splitByGrapheme.png');
  });
  await step('typing in some text', () async {
    await canvasUtil.press('a');
    await canvasUtil.press('b');
    await canvasUtil.press('c');
    await canvasUtil.press('Enter');
    await textBoxutil.executeInBrowser(
        'positionAtOrigin', {'splitByGrapheme': splitByGrapheme});
    expectMatchesSnapshot(
        await canvasUtil.screenshot(), '4-after-typing-$splitByGrapheme.png');
  });
  await step('pasting some previously copied text', () async {
    final pastePoint = await textBoxutil.getCanvasCursorPositionAt(35);
    await canvasUtil.click(position: pastePoint, delay: delay);
    await canvasUtil.ctrlV();
    await textBoxutil.executeInBrowser(
        'positionAtOrigin', {'splitByGrapheme': splitByGrapheme});
    expectMatchesSnapshot(await canvasUtil.screenshot(),
        '5-after-pasting-splitByGrapheme-$splitByGrapheme.png',
        maxDiffPixelRatio: 0.03);
  });
  await step('adding a new line when there is no style', () async {
    // go back where we have 2 empty lines, after abc.
    final clickPointEnd = await textBoxutil.getCanvasCursorPositionAt(20);
    await canvasUtil.click(position: clickPointEnd, delay: delay);
    await page.mouse.down();
    await page.mouse.move(1, clickPointEnd.y + 150, steps: 15);
    await page.mouse.up();
    // we remove them because space is finishing
    await canvasUtil.press('Backspace');
    await textBoxutil.executeInBrowser(
        'positionAtOrigin', {'splitByGrapheme': splitByGrapheme});
    // lets click where style end to show that we can add new line without carrying over
    final clickPointYellow = await textBoxutil.getCanvasCursorPositionAt(45);
    await canvasUtil.click(position: clickPointYellow, delay: delay);
    await canvasUtil.press('Enter');
    // this part of test is valid if the new line is after a styled char,
    // and there is no style on the part of text that follows, but there is visible text.
    await textBoxutil.executeInBrowser(
        'positionAtOrigin', {'splitByGrapheme': splitByGrapheme});
    // TS `expect(page).toHaveScreenshot(name, { clip, maxDiffPixelRatio })`
    expectMatchesSnapshot(
        await page.raw.screenshot(
            clip: math.Rectangle(0, clickPointYellow.y - 20, 120, 120)),
        '6-after-adding-a-newline-splitByGrapheme-$splitByGrapheme.png',
        maxDiffPixelRatio: 0.029);
  });
}

void main() {
  e2eSetup('text/adding_text');

  for (final splitByGrapheme in [true, false]) {
    e2eTest(
        'adding new lines and copy paste - splitByGrapheme: $splitByGrapheme',
        (page, canvasUtil) => body(page, canvasUtil, splitByGrapheme));
  }
}
