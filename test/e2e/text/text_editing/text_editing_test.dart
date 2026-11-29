// Port of packages/e2e/tests/text/text-editing/index.spec.ts
// (browser app: app.dart).
//
// Snapshot names are the Playwright-sanitized file names of the goldens
// (`exit_editing.png` → `exit-editing.png`, ...).
@TestOn('vm')
library;

import 'dart:math' as math;

import '../../support/e2e.dart';

Future<void> body(E2EPage page, CanvasUtil canvasUtil) async {
  final textboxUtil = ObjectUtil(page, 'textbox');
  final textCenter = await textboxUtil.getObjectCenter();

  expectMatchesSnapshot(await canvasUtil.screenshot(), 'initial.png');

  await canvasUtil.click(
    position: textCenter,
    clickCount: 2,
    delay: const Duration(milliseconds: 200),
  );

  expectMatchesSnapshot(await canvasUtil.screenshot(), 'start.png');

  await page.locator('textarea').pressSequentially(
        'insert text in a textbox from the keyboard will wrap text on current textbox width',
        // delay: 160,
      );
  await textboxUtil.positionByLeftTop(const math.Point(50, 0));

  expectMatchesSnapshot(await canvasUtil.screenshot(), 'typed.png');

  final mrControlPoint = await textboxUtil.getObjectControlPoint('mr');

  // click outside to stop editing
  await canvasUtil.click(
    position: math.Point(mrControlPoint.x + 20, mrControlPoint.y),
    clickCount: 1,
    delay: const Duration(milliseconds: 200),
  );
  expectMatchesSnapshot(await canvasUtil.screenshot(), 'exit-editing.png');

  // click the object to select it
  await canvasUtil.click(position: textCenter);

  // drag the mr control
  await page.mouse.move(mrControlPoint.x, mrControlPoint.y);
  await page.mouse.down();
  await page.mouse.move(mrControlPoint.x + 300, mrControlPoint.y, steps: 40);
  await textboxUtil.positionByLeftTop(const math.Point(50, 0));
  expectMatchesSnapshot(await canvasUtil.screenshot(), 'increase-width-mr.png');
  // drag in the opposite direction
  await page.mouse.move(mrControlPoint.x - 300, mrControlPoint.y, steps: 60);
  await page.mouse.up();
  await textboxUtil.positionByLeftTop(const math.Point(50, 0));

  expectMatchesSnapshot(await canvasUtil.screenshot(), 'decrease-width-mr.png');

  // drag the ml control
  final mlControlPoint = await textboxUtil.getObjectControlPoint('ml');
  await page.mouse.move(mlControlPoint.x, mlControlPoint.y);
  await page.mouse.down();
  await page.mouse.move(mlControlPoint.x - 300, mlControlPoint.y, steps: 40);
  await textboxUtil.positionByLeftTop(const math.Point(50, 0));

  expectMatchesSnapshot(await canvasUtil.screenshot(), 'increase-width-ml.png');
  // drag in the opposite direction
  await page.mouse.move(mlControlPoint.x + 300, mlControlPoint.y, steps: 60);
  await page.mouse.up();
  await textboxUtil.positionByLeftTop(const math.Point(50, 0));

  expectMatchesSnapshot(await canvasUtil.screenshot(), 'decrease-width-ml.png');
}

void main() {
  e2eSetup('text/text_editing');

  e2eTest('textbox typing and resizing', body);
}
