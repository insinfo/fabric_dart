// Port of packages/e2e/tests/text/drag&drop/index.spec.ts (browser app:
// app.dart).
//
// PORT NOTE: Playwright emulates native HTML5 drag & drop in Chromium through
// CDP drag interception for every mouse move with the button pressed
// (`dragstart` → `Input.dispatchDragEvent` `dragEnter`/`dragOver`/`drop`).
// Every test enables the same emulation in the harness
// (`page.mouse.nativeDragAndDrop = true`, see test/e2e/support/page.dart).
@TestOn('vm')
library;

import 'dart:convert';
import 'dart:math' as math;

import 'package:puppeteer/puppeteer.dart' as pp;

import '../../support/e2e.dart';

const dragA = 'fabric';
const dragB = 'em ipsum\ndolor\nsit Amet2\nconsectge';

/// Playwright page settings of this spec (see the PORT NOTEs).
Future<void> setupPlaywrightPage(E2EPage page) async {
  // PORT NOTE: playwright.config.ts sets `use.viewport` 900x700, but the
  // chromium project spreads `devices['Desktop Chrome']` (viewport 1280x720)
  // over it: the `page.screenshot()` goldens (6, 7) are 1280x720.
  await page.raw.setViewport(
      pp.DeviceViewport(width: 1280, height: 720, deviceScaleFactor: 1));
  page.mouse.nativeDragAndDrop = true;
}

Future<void> selectFabricInA(E2EPage page) {
  final canvas = page.locator('canvas').nth(1);
  return step('select "$dragA" in A', () async {
    await canvas.click(position: const math.Point(130, 50));
    await page.mouse.dblclick(130, 50);
    await canvas.hover(position: const math.Point(130, 40));
  });
}

Future<String> readEventStream(CanvasUtil canvasUtil) async =>
    jsonStringify(await canvasUtil.executeInBrowser('readEventStream'));

/// `a.setPositionByOrigin(...)`, `b.setPositionByOrigin(...)`,
/// `fCanvas.renderAll()` (not awaited in TS; the calls are still run in
/// order before the next awaited call).
Future<void> resetPositions(TextUtil a, TextUtil b, CanvasUtil fCanvas) async {
  await a.setPositionByOrigin(const math.Point(150, 20), 'center', 'top');
  await b.setPositionByOrigin(const math.Point(400, 20), 'left', 'top');
  await fCanvas.renderAll();
}

Future<void> dragAndDropBody(E2EPage page, CanvasUtil canvasUtil) async {
  await setupPlaywrightPage(page);
  final canvas = page.locator('canvas').nth(1);
  final textarea = page.locator('#textarea');
  final a = TextUtil(page, 'a');
  final b = TextUtil(page, 'b');
  final fCanvas = CanvasUtil(page, 'canvas');

  await selectFabricInA(page);

  await step('click sets the cursor', () async {
    await page.mouse.move(130, 50);
    await page.mouse.down();
    expect(await a.executeInBrowser('dragDelegateState'), [true, true]);
    expect(await a.isCursorActive(), isFalse);
    await page.mouse.up();
    expect(await a.executeInBrowser('dragDelegateState'), [false, false]);
    await a.expectObjectToMatch({
      'selectionStart': 3,
      'selectionEnd': 3,
    });
    expect(await a.isCursorActive(), isTrue);
  });

  await selectFabricInA(page);

  // clean the stream
  await readEventStream(canvasUtil);

  await step('drag A & drop on self at end', () async {
    await page.mouse.down();
    await page.mouse.move(0, 140, steps: 10);
    await page.mouse.move(435, 55, steps: 10);
    expectMatchesSnapshot(
      await canvas.screenshot(),
      '1-drag-fabric-over-lor-em.png',
      reason: '1. drag "$dragA" over "lor|em" (A => B)',
    );
    await page.mouse.move(400, 70, steps: 10);
    await page.mouse.move(250, 130, steps: 10);
    await page.mouse.move(240, 140, steps: 10);

    expectMatchesSnapshot(
      await canvas.screenshot(),
      '2-before-drop-fabric-after-sandbox.png',
      reason: '2. before dropping "$dragA" => "sandbox|" (A => A)',
    );
    await page.mouse.up();
    await resetPositions(a, b, fCanvas);
    expectMatchesSnapshot(
      await canvas.screenshot(),
      '3-drop-fabric-after-sandbox.png',
      reason: '3. drop "$dragA" => "sandbox|$dragA" (A => A)',
    );
    expectMatchesTextSnapshot(
        await readEventStream(canvasUtil), '3-events.json');
  });

  await step('drag & drop to B(3) = "lor|$dragA|em"', () async {
    await canvas.dragTo(
      canvas,
      sourcePosition: const math.Point(230, 140),
      targetPosition: const math.Point(435, 55),
    );
    // expect(await page.evaluate(() => document.activeElement)).toBe(
    //   await b.executeInBrowser((text) => text.hiddenTextarea),
    // );
    await resetPositions(a, b, fCanvas);
    expectMatchesSnapshot(
      await canvas.screenshot(),
      '4-drop--lor-fabric-em.png',
      reason: '4. drag & drop "$dragA" => "lor|$dragA|em" (A => B(3))',
    );
    expectMatchesTextSnapshot(
        await readEventStream(canvasUtil), '4-events.json');
  });

  await step('select B', () async {
    await canvas.click(position: const math.Point(598, 59));
    await page.mouse.down();
    await page.mouse.move(580, 300, steps: 40);
    await page.mouse.up();
    await readEventStream(canvasUtil);
  });

  await step('drag & drop to A(4) = ".js |$dragB|sandbox"', () async {
    await resetPositions(a, b, fCanvas);
    await canvas.dragTo(
      canvas,
      sourcePosition: const math.Point(580, 280),
      targetPosition: const math.Point(120, 55),
    );
    // expect(await page.evaluate(() => document.activeElement)).toBe(
    //   await a.executeInBrowser((text) => text.hiddenTextarea),
    // );
    await resetPositions(a, b, fCanvas);
    expectMatchesSnapshot(
      await canvas.screenshot(),
      '5-js-em-ips.png',
      reason: '5. drag & drop "$dragB" => ".js |$dragB|sandbox" (B => A(4))',
    );
    expectMatchesTextSnapshot(
        await readEventStream(canvasUtil), '5-events.json');
  });

  await step('drag & drop to textarea = ".js |$dragB|sandbox"', () async {
    await canvas.dragTo(
      textarea,
      sourcePosition: const math.Point(120, 55),
    );
    // expect(await page.evaluate(() => document.activeElement)).toBe(
    //   await textarea.elementHandle()
    // );
    expectMatchesSnapshot(
      await page.screenshot(),
      '6-drop-textarea.png',
      reason: '6. drag & drop ".js |$dragB|sandbox" to textarea '
          '(A => textarea)',
    );
    expectMatchesTextSnapshot(
        await readEventStream(canvasUtil), '6-events.json');
  });

  await step('drag & drop "dolor" from textarea to B = "lor|dolor|fabrictur"',
      () async {
    await resetPositions(a, b, fCanvas);
    await dropExternalText(canvas, x: 435, y: 55, text: 'dolor');
    await b.expectObjectToMatch({
      'text': 'lordolorfabrictur',
    });
    // expect(await page.evaluate(() => document.activeElement)).toBe(
    //   await b.executeInBrowser((text) => text.hiddenTextarea),
    // );
    expectMatchesSnapshot(
      await page.screenshot(),
      '7-drop-textarea-to-B-lor-dolor-fabrictur.png',
      reason: '7. drag & drop "dolor" to B = "lor|dolor|fabrictur" '
          '(textarea => B)',
    );
    await readEventStream(canvasUtil);
  });
}

const disablingOptions = [
  (
    disabled: 'onDragStart',
    expected: {
      'text': 'fabric.js sandbox',
      'selectionStart': 0,
      'selectionEnd': 6,
    },
  ),
  (
    disabled: 'draggableTextDelegate#start',
    expected: {
      'text': 'fabric.js sandbox',
      'selectionStart': 3,
      'selectionEnd': 17,
    },
  ),
  (
    disabled: 'draggableTextDelegate#isActive',
    expected: {
      'text': 'fabric.js sandbox',
      'selectionStart': 0,
      'selectionEnd': 6,
    },
  ),
];

/// Playwright file name of `disabling-drag-${options.disabled}.events.json`.
String _disablingDragSnapshot(String disabled) =>
    'disabling-drag-${disabled.replaceAll('#', '-')}-events.json';

Future<void> disablingDragBody(E2EPage page, CanvasUtil canvasUtil,
    ({String disabled, Map<String, Object> expected}) options) async {
  await setupPlaywrightPage(page);
  final a = TextUtil(page, 'a');
  await step('disable dragging',
      () => a.executeInBrowser('disableDrag', {'disabled': options.disabled}));
  await selectFabricInA(page);
  await readEventStream(canvasUtil);

  await step('drag to end of text', () async {
    await page.mouse.down();
    await page.mouse.move(240, 140, steps: 40);
    await a.expectObjectToMatch(options.expected);
    expectMatchesTextSnapshot(await readEventStream(canvasUtil),
        _disablingDragSnapshot(options.disabled));
  });
}

Future<void> disablingDropBody(E2EPage page, CanvasUtil canvasUtil) async {
  await setupPlaywrightPage(page);
  final canvas = page.locator('canvas').nth(1);
  final a = TextUtil(page, 'a');
  final b = TextUtil(page, 'b');
  await step('disable dropping', () async {
    await a.executeInBrowser('disableDrop');
    await b.executeInBrowser('disableDrop');
  });

  await step('drop A on self', () async {
    await selectFabricInA(page);
    await readEventStream(canvasUtil);
    await canvas.dragTo(
      canvas,
      sourcePosition: const math.Point(130, 40),
      targetPosition: const math.Point(240, 140),
    );
    await a.expectObjectToMatch({'text': 'fabric.js sandbox'});
    expectMatchesTextSnapshot(
        await readEventStream(canvasUtil), 'disabling-drop-A-events.json');
  });

  await step('drop A on B', () async {
    await selectFabricInA(page);
    await readEventStream(canvasUtil);
    await canvas.dragTo(
      canvas,
      sourcePosition: const math.Point(130, 40),
      targetPosition: const math.Point(435, 55),
    );
    await a.expectObjectToMatch({'text': 'fabric.js sandbox'});
    await b.expectObjectToMatch({
      'text': 'lorem ipsum\ndolor\nsit Amet2\nconsectgetur',
    });
    expectMatchesTextSnapshot(
        await readEventStream(canvasUtil), 'disabling-drop-B-events.json');
  });
}

/// Result of [waitForDataTransfer]: drag image PNG, `{x, y}` offset passed
/// to `setDragImage` and the rest of the event detail (`{data}`).
typedef DragImageData = (List<int>, Map<String, Object?>, Map<String, Object?>);

/// TS `waitForDataTransfer` + `canvas.dispatchEvent('dragstart',
/// dragEvent)` + `await trigger`.
///
/// Playwright `locator.dispatchEvent('dragstart', { dataTransfer })` creates
/// `new DragEvent(type, { bubbles: true, cancelable: true, composed: true,
/// ...eventInit })` and dispatches it on the element.
Future<DragImageData> dispatchDragStartAndWaitForDataTransfer(
    E2EPage page, Locator canvas, XY point) async {
  final (dataTransfer, trigger) = await step('initialize drag start', () async {
    await canvas.hover(position: point);
    await page.mouse.down();
    final dataTransfer = await page.raw.evaluateHandle(r'''() =>
      Object.defineProperties(new DataTransfer(), {
        __data: {
          value: {},
        },
        setDragImage: {
          value(image, x, y) {
            window.dispatchEvent(
              new CustomEvent('drag:data', {
                detail: { image, x, y, data: this.__data },
              }),
            );
          },
        },
        setData: {
          value(type, value) {
            let out = value;
            try {
              out = JSON.parse(value);
            } catch (error) {}
            this.__data[type] = out;
          },
        },
      })''');
    final trigger = page.raw.evaluate<Map<String, dynamic>>(r'''() =>
      new Promise((resolve) =>
        window.addEventListener(
          'drag:data',
          ({ detail: { image, ...rest } }) =>
            resolve({
              image: image.toDataURL(`image/png`, 1),
              ...rest,
            }),
          { once: true },
        ),
      )''');
    return (dataTransfer, trigger);
  });
  final element = await canvas.elementHandle();
  await element.evaluate(
      '(element, dataTransfer) => { element.dispatchEvent(new DragEvent('
      "'dragstart', { bubbles: true, cancelable: true, composed: true, "
      'dataTransfer })); }',
      args: [dataTransfer]);
  final result = await trigger;
  final image = result['image'] as String;
  final rest = {
    for (final e in result.entries)
      if (e.key != 'image' && e.key != 'x' && e.key != 'y') e.key: e.value,
  };
  return (
    // binaryToBuffer
    base64Decode(image.substring(image.indexOf(',') + 1)),
    {'x': result['x'], 'y': result['y']},
    rest,
  );
}

Future<void> dropExternalText(Locator canvas,
    {required num x, required num y, required String text}) {
  return step('drop external text "$text"', () async {
    final element = await canvas.elementHandle();
    await element.evaluate(r'''(element, args) => {
        const { x, y, text } = args;
        const dataTransfer = new DataTransfer();
        dataTransfer.setData('text/plain', text);
        const { left, top } = element.getBoundingClientRect();
        element.dispatchEvent(
          new DragEvent('drop', {
            bubbles: true,
            cancelable: true,
            clientX: left + x,
            clientY: top + y,
            dataTransfer,
          }),
        );
      }''', args: [
      {'x': x, 'y': y, 'text': text}
    ]);
  });
}

Future<void> dragImageABody(E2EPage page, CanvasUtil canvasUtil) async {
  await setupPlaywrightPage(page);
  final canvas = page.locator('canvas').nth(1);

  await step('select word', () async {
    await canvas.click(position: const math.Point(130, 50));
    await page.mouse.dblclick(130, 50);
  });

  await step('start dragging', () async {
    final (image, position, data) =
        await dispatchDragStartAndWaitForDataTransfer(
            page, canvas, const math.Point(130, 40));
    expectMatchesSnapshot(image, 'drag-image-fabric.png',
        maxDiffPixelRatio: 0.03, reason: 'drag image A: "$dragA"');
    expectMatchesJsonSnapshot(
        {'position': position, ...data}, 'drag-image-fabric.json',
        reason: 'drag image A position: "$dragA"');
  });
}

Future<void> dragImageBBody(E2EPage page, CanvasUtil canvasUtil) async {
  await setupPlaywrightPage(page);
  final canvas = page.locator('canvas').nth(1);

  await step('select word', () async {
    await page.mouse.dblclick(435, 55);
    await canvas.click(position: const math.Point(435, 55));
    await page.mouse.down();
    await page.mouse.move(580, 300, steps: 40);
    await page.mouse.up();
  });

  await step('start dragging', () async {
    final (image, position, data) =
        await dispatchDragStartAndWaitForDataTransfer(
            page, canvas, const math.Point(500, 280));
    expectMatchesSnapshot(image, 'drag-image-em---tge.png',
        reason: 'drag image B: "$dragB"');
    expectMatchesJsonSnapshot(
        {'position': position, ...data}, 'drag-image-em---tge.json',
        reason: 'drag image B position: "$dragB"');
  });
}

void main() {
  e2eSetup('text/drag_and_drop');

  e2eTest('Drag & Drop', dragAndDropBody);

  for (final options in disablingOptions) {
    e2eTest('Disabling Drag & Drop by disabling ${options.disabled}',
        (page, canvasUtil) => disablingDragBody(page, canvasUtil, options));
  }

  e2eTest('Disabling Drop', disablingDropBody);

  e2eTest('Drag Image A', dragImageABody);

  e2eTest('Drag Image B', dragImageBBody);
}
