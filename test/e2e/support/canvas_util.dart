// VM side: port of packages/e2e/utils/CanvasUtil.ts.
@TestOn('vm')
library;

import 'dart:io';
import 'dart:math' as math;

import 'package:test/test.dart';

import 'object_util.dart';
import 'page.dart';

class CanvasUtil {
  CanvasUtil(this.page, [this.selector = '#canvas']);

  final E2EPage page;

  /// Selector of the (lower) canvas element passed to the fabric `Canvas`.
  final String selector;

  /// `[data-fabric="wrapper"]` containing [selector].
  Locator get wrapper =>
      page.locator('[data-fabric="wrapper"]').filter(has: selector);

  /// `[data-fabric="top"]` of [wrapper].
  Locator get upperCanvas => wrapper.locator('[data-fabric="top"]');

  /// TS `click(clickProperties)` (Playwright `locator.click`).
  Future<void> click(
          {XY? position,
          List<String> modifiers = const [],
          int clickCount = 1,
          Duration? delay}) =>
      upperCanvas.click(
          position: position,
          modifiers: modifiers,
          clickCount: clickCount,
          delay: delay);

  Future<void> makeActiveSelectionWith(List<ObjectUtil> objects) async {
    for (final objectUtil in objects) {
      await click(
        modifiers: ['Shift'],
        position: await objectUtil.getObjectCenter(),
      );
    }
  }

  Future<void> makeActiveSelectionByDragging(List<ObjectUtil> objects) async {
    final points = <math.Point<double>>[];
    for (final objectUtil in objects) {
      points.addAll(await objectUtil.getObjectCoords());
    }
    final bbox = await page.call('makeBoundingBoxFromPoints', {
      'points': [for (final p in points) pointToJson(p)],
    }) as Map;
    final left = bbox['left'] as num, top = bbox['top'] as num;
    final width = bbox['width'] as num, height = bbox['height'] as num;
    await clickAndDrag(
      math.Point(left - 20, top - 20),
      math.Point(left + width + 20, top + height + 20),
    );
  }

  Future<void> clickAndDrag(XY point, XY dragTo, [int steps = 20]) async {
    await page.mouse.move(point.x, point.y);
    await page.mouse.down();
    await page.mouse.move(dragTo.x, dragTo.y, steps: steps);
    await page.mouse.up();
  }

  Future<void> press(String keyPressed) =>
      page.keyboard.press(keyPressed, delay: const Duration(milliseconds: 200));

  Future<void> ctrlC() {
    final modifier = Platform.isMacOS ? 'Meta' : 'Control';
    return page.keyboard.press('$modifier+KeyC');
  }

  Future<void> ctrlV() {
    final modifier = Platform.isMacOS ? 'Meta' : 'Control';
    return page.keyboard.press('$modifier+KeyV');
  }

  /// PNG screenshot of [wrapper] (`omitBackground: true` by default, as TS).
  Future<List<int>> screenshot({bool omitBackground = true}) =>
      wrapper.screenshot(omitBackground: omitBackground);

  Future<void> renderAll() => executeInBrowser('renderAll');

  /// TS `executeInBrowser((canvas, context) => ..., context)`: runs the
  /// command registered with `registerCanvasCommand(command, ...)` in the
  /// test's `app.dart` against this canvas. Returns the JSON-decoded result.
  Future<dynamic> executeInBrowser(String command,
          [Map<String, Object?> context = const {}]) =>
      page.call(command, {...context, r'$selector': selector});
}
