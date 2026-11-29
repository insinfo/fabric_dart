// NEW test, NOT a port: packages/e2e/tests/controls/touch-scrolling has only
// an index.ts (ported in app.dart) and no index.spec.ts — upstream uses it as
// a page for MANUAL verification (600x4000 canvas, allowTouchScrolling, blue
// 50x50 rect). This file automates that manual check with real touch input
// emulated in Chrome through CDP (`Emulation.setTouchEmulationEnabled` +
// `Input.dispatchTouchEvent`, see support/touch.dart), which produces native
// touch scrolling honoring `touch-action` even in headless Chrome.
//
// Every scenario was also run against upstream fabric.js (`upstreamTest`
// oracle, README.md) with identical results (scrollY, active object, rect
// position, touch-action, defaultPrevented of the touch events).
//
// Upstream behavior worth knowing (Canvas.ts `_onTouchStart`/`_onMouseMove`,
// CanvasDOMManager.ts `applyCanvasStyle`):
// * `touch-action` is set once, from the `allowTouchScrolling` CONSTRUCTOR
//   option. index.ts assigns `canvas.allowTouchScrolling = true` after
//   construction, so its canvases keep `touch-action: none` and the manual
//   page never scrolls by touch over the canvas (last test). The other tests
//   recreate the canvas (`recreateCanvas` command) passing the option.
// * with allowTouchScrolling, touchstart is only prevented when it hits the
//   ALREADY active object (or in drawing mode): touching an unselected object
//   selects it and lets the page scroll; dragging the active object moves it
//   and blocks scrolling.
@TestOn('vm')
library;

import 'dart:math' as math;

import '../../support/e2e.dart';
import '../../support/touch.dart';

/// Computed `touch-action` of the lower and upper canvas.
Future<List<String>> canvasTouchActions(E2EPage page) async =>
    (await page.evaluate<List<dynamic>>('() => [...document.querySelectorAll('
            '"canvas")].map((c) => getComputedStyle(c).touchAction)'))!
        .cast<String>();

Future<Object?> activeObjectId(CanvasUtil canvasUtil) =>
    canvasUtil.executeInBrowser('activeObjectId');

Future<math.Point<num>> rectLeftTop(ObjectUtil rectUtil) async {
  final props = await rectUtil.executeInBrowser('snapshotProperties', {
    'keys': ['left', 'top']
  }) as Map;
  return math.Point(props['left'] as num, props['top'] as num);
}

Future<void> recreateCanvas(E2EPage page,
        {required bool allowTouchScrolling, bool asOption = true}) =>
    page.call('recreateCanvas',
        {'allowTouchScrolling': allowTouchScrolling, 'asOption': asOption});

Future<(Touchscreen, TouchEventRecorder)> enableTouch(E2EPage page) async {
  final touch = Touchscreen(page);
  await touch.enable();
  final recorder = TouchEventRecorder(page);
  await recorder.install();
  return (touch, recorder);
}

const _emptyFrom = math.Point(300, 500);
const _emptyTo = math.Point(300, 200);

Future<void> touchActionBody(E2EPage page, CanvasUtil canvasUtil) async {
  await step('index.ts (assigned after construction): none', () async {
    expect(await canvasTouchActions(page), ['none', 'none']);
  });
  await step('allowTouchScrolling: true option: manipulation', () async {
    await recreateCanvas(page, allowTouchScrolling: true);
    expect(await canvasTouchActions(page), ['manipulation', 'manipulation']);
  });
  await step('allowTouchScrolling: false option: none', () async {
    await recreateCanvas(page, allowTouchScrolling: false);
    expect(await canvasTouchActions(page), ['none', 'none']);
  });
}

Future<void> scrollOnEmptyAreaBody(E2EPage page, CanvasUtil canvasUtil) async {
  final (touch, recorder) = await enableTouch(page);
  await recreateCanvas(page, allowTouchScrolling: true);
  await step('drag the finger up on an empty area', () async {
    await touch.drag(_emptyFrom, _emptyTo);
  });
  expect(await waitScrollSettled(page), greaterThan(200),
      reason: 'the page scrolls natively');
  expect(await activeObjectId(canvasUtil), isNull,
      reason: 'no selection / active object');
  final events = await recorder.take();
  expect(events.where((e) => e.type == 'touchmove'), isNotEmpty);
  expect(events.where((e) => e.defaultPrevented), isEmpty,
      reason: 'fabric does not prevent the touch events');
}

Future<void> dragRectBody(E2EPage page, CanvasUtil canvasUtil) async {
  final (touch, recorder) = await enableTouch(page);
  await recreateCanvas(page, allowTouchScrolling: true);
  final rectUtil = ObjectUtil(page, 'rect');
  // room to drag the finger up over the rect
  await rectUtil.executeInBrowser('setPositionByOrigin', {
    'point': {'x': 50, 'y': 400},
    'originX': 'left',
    'originY': 'top',
  });
  final start = await rectLeftTop(rectUtil);
  final center = await rectUtil.getObjectCenter();

  await step('first touch on the unselected rect selects it and scrolls',
      () async {
    await touch.drag(center, math.Point(center.x, center.y - 300));
    expect(await waitScrollSettled(page), greaterThan(200));
    expect(await activeObjectId(canvasUtil), 'rect');
    expect(await rectLeftTop(rectUtil), start);
    final events = await recorder.take();
    expect(events.where((e) => e.defaultPrevented), isEmpty);
    await page.evaluate<void>('() => window.scrollTo(0, 0)');
    expect(await waitScrollSettled(page), 0);
  });

  await step('dragging the active rect moves it and does not scroll', () async {
    await touch.drag(center, math.Point(center.x + 100, center.y - 300));
    expect(await waitScrollSettled(page), 0);
    expect(await activeObjectId(canvasUtil), 'rect');
    expect(
        await rectLeftTop(rectUtil), math.Point(start.x + 100, start.y - 300));
    final events = await recorder.take();
    expect(events.first.type, 'touchstart');
    expect(events.first.defaultPrevented, isTrue,
        reason: 'touchstart on the active object is prevented');
  });
}

Future<void> noScrollWithoutAllowTouchScrollingBody(
    E2EPage page, CanvasUtil canvasUtil) async {
  final (touch, recorder) = await enableTouch(page);
  await recreateCanvas(page, allowTouchScrolling: false);
  await step('drag the finger up on an empty area', () async {
    await touch.drag(_emptyFrom, _emptyTo);
  });
  expect(await waitScrollSettled(page), 0);
  expect(await activeObjectId(canvasUtil), isNull);
  final events = await recorder.take();
  final startMove =
      events.where((e) => e.type == 'touchstart' || e.type == 'touchmove');
  expect(startMove, isNotEmpty);
  expect(startMove.every((e) => e.defaultPrevented), isTrue,
      reason: 'touchstart/touchmove are prevented');
}

Future<void> indexTsAsIsBody(E2EPage page, CanvasUtil canvasUtil) async {
  final (touch, recorder) = await enableTouch(page);
  await step('drag the finger up on an empty area', () async {
    await touch.drag(_emptyFrom, _emptyTo);
  });
  expect(await waitScrollSettled(page), 0,
      reason: 'touch-action: none blocks native scrolling');
  expect(await activeObjectId(canvasUtil), isNull);
  final events = await recorder.take();
  expect(events.where((e) => e.defaultPrevented), isEmpty,
      reason: 'allowTouchScrolling is true: fabric does not prevent');
}

void main() {
  e2eSetup('controls/touch_scrolling');

  e2eTest('touch-action follows the allowTouchScrolling constructor option',
      touchActionBody);
  e2eTest(
      'allowTouchScrolling: dragging up on an empty area scrolls the page '
      'without selecting',
      scrollOnEmptyAreaBody);
  e2eTest(
      'allowTouchScrolling: dragging the active rect moves it without '
      'scrolling',
      dragRectBody);
  e2eTest('no allowTouchScrolling: dragging on an empty area does not scroll',
      noScrollWithoutAllowTouchScrollingBody);
  e2eTest(
      'index.ts as is (allowTouchScrolling assigned after construction): '
      'touch-action none, no scroll',
      indexTsAsIsBody);
}
