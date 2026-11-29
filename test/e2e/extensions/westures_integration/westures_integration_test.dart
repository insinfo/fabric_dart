// NEW test, NOT a port: `@fabricjs/westures-integration` has no tests
// upstream (neither unit nor e2e). Browser app: app.dart.
//
// Real multi-touch through CDP (support/touch.dart:
// `Emulation.setTouchEmulationEnabled` + `Input.dispatchTouchEvent` with two
// fingers). Chrome turns the touches into `pointerType: 'touch'` pointer
// events, which drive the westures port (Region → Pinch / Rotate / Tap) and,
// through `fireEventFromPointerEvent`, the fabric `pinch` / `rotate` /
// `mouse:dblclick` / `mouse:tripleclick` events and the pinch/rotate
// handlers. Asserts properties (scaleX, angle, zoom, fired events), no
// golden PNG.
//
// westures smooths Pinch/Rotate output when `matchMedia('(pointer: coarse)')`
// matches at gesture creation (true with touch emulation): the expected
// values are computed from the touch points with the same cascade average,
// one emitted value per `touchMove` (each move waits a frame so Chrome does
// not coalesce pointermoves).
@TestOn('vm')
library;

import 'dart:math' as math;

import '../../support/e2e.dart';
import '../../support/touch.dart';

const _frame = Duration(milliseconds: 40);

/// westures `Smoothable.next` over [values] (identity [identity]).
List<double> smoothed(List<double> values, double identity, bool coarse) {
  if (!coarse) return values;
  var cascade = identity;
  return [for (final v in values) cascade = (cascade + v) / 2];
}

double product(Iterable<double> values) =>
    values.fold<double>(1, (p, v) => p * v);

class _Setup {
  _Setup(this.touch, this.coarse);
  final Touchscreen touch;
  final bool coarse;
}

/// Enables touch emulation, then installs the gestures (`addGestures` +
/// pinch/rotate handlers) so westures sees the coarse pointer.
Future<_Setup> enableGestures(E2EPage page, CanvasUtil canvasUtil) async {
  final touch = Touchscreen(page);
  await touch.enable();
  final info = await canvasUtil.executeInBrowser('addGestures') as Map;
  expect(info['touchAction'], 'none');
  return _Setup(touch, info['coarse'] == true);
}

Future<List<Map>> takeEvents(E2EPage page, [String? name]) async {
  final events = ((await page.call('takeEvents')) as List).cast<Map>();
  return name == null
      ? events
      : events.where((e) => e['name'] == name).toList();
}

Future<Map> readState(CanvasUtil canvasUtil) async =>
    await canvasUtil.executeInBrowser('readState') as Map;

/// Two-finger gesture: finger 0 stays at [fixed], finger 1 starts at
/// `path.first` and moves through the rest of [path].
Future<void> twoFingers(Touchscreen touch, math.Point<num> fixed,
    List<math.Point<num>> path) async {
  await touch.start([TouchFinger(0, fixed)]);
  await Future<void>.delayed(_frame);
  await touch.start([TouchFinger(1, path.first)]);
  for (final p in path.skip(1)) {
    await Future<void>.delayed(_frame);
    await touch.move([TouchFinger(1, p)]);
  }
  await Future<void>.delayed(_frame);
  await touch.end([1]);
  await touch.end([0]);
}

Future<void> tap(Touchscreen touch, math.Point<num> p) async {
  await touch.start([TouchFinger(0, p)]);
  await touch.end([0]);
}

/// Average distance of the two fingers to their centroid = half the
/// separation.
double halfDistance(math.Point<num> a, math.Point<num> b) =>
    a.distanceTo(b) / 2;

/// Angle from the centroid to finger 1 (westures averages the deltas of both
/// fingers, which are equal for two fingers).
double angleOf(math.Point<num> a, math.Point<num> b) =>
    math.atan2(b.y - a.y, b.x - a.x);

void main() {
  e2eSetup('extensions/westures_integration');

  e2eTest('pinch on the active object scales it', (page, canvasUtil) async {
    final s = await enableGestures(page, canvasUtil);
    await canvasUtil.executeInBrowser('activateRect');
    const fixed = math.Point(300, 200); // rect center
    final path = [for (var x = 340; x <= 380; x += 10) math.Point(x, 200)];
    await twoFingers(s.touch, fixed, path);

    final pinches = await takeEvents(page, 'pinch');
    final raw = [
      for (var i = 1; i < path.length; i++)
        halfDistance(fixed, path[i]) / halfDistance(fixed, path[i - 1]),
    ];
    final expected = smoothed(raw, 1, s.coarse);
    expect(pinches.map((e) => e['target']), everyElement('rect'));
    expect(pinches.map((e) => e['pointerType']), everyElement('touch'));
    expect(
        pinches.map((e) => (e['scale'] as num).toDouble()),
        pairwiseCompare(expected, (double a, double b) => (a - b).abs() < 1e-9,
            'close to'));
    final state = await readState(canvasUtil);
    expect(state['scaleX'], closeTo(product(expected), 1e-9));
    expect(state['scaleY'], closeTo(product(expected), 1e-9));
    if (!s.coarse) expect(state['scaleX'], closeTo(2, 1e-9));
    expect(state['scaleX'], greaterThan(1.5));
    expect(state['zoom'], 1);
  });

  e2eTest('pinch outside of objects zooms the canvas',
      (page, canvasUtil) async {
    final s = await enableGestures(page, canvasUtil);
    const fixed = math.Point(50, 450);
    final path = [for (var x = 90; x <= 130; x += 10) math.Point(x, 450)];
    await twoFingers(s.touch, fixed, path);

    final pinches = await takeEvents(page, 'pinch');
    final raw = [
      for (var i = 1; i < path.length; i++)
        halfDistance(fixed, path[i]) / halfDistance(fixed, path[i - 1]),
    ];
    final expected = smoothed(raw, 1, s.coarse);
    expect(pinches.map((e) => e['target']), everyElement(isNull));
    expect(pinches, hasLength(expected.length));
    final state = await readState(canvasUtil);
    expect(state['zoom'], closeTo(product(expected), 1e-9));
    if (!s.coarse) expect(state['zoom'], closeTo(2, 1e-9));
    expect(state['scaleX'], 1);
  });

  e2eTest('rotate on the active object rotates it', (page, canvasUtil) async {
    final s = await enableGestures(page, canvasUtil);
    await canvasUtil.executeInBrowser('activateRect');
    const fixed = math.Point(300, 200); // rect center
    // finger 1 turns 90° clockwise (screen) around finger 0, radius 60
    final path = [
      for (var deg = 0; deg <= 90; deg += 15)
        math.Point(
          (300 + 60 * math.cos(deg * math.pi / 180)).round(),
          (200 + 60 * math.sin(deg * math.pi / 180)).round(),
        ),
    ];
    await twoFingers(s.touch, fixed, path);

    final rotations = await takeEvents(page, 'rotate');
    final raw = [
      for (var i = 1; i < path.length; i++)
        angleOf(fixed, path[i]) - angleOf(fixed, path[i - 1]),
    ];
    final expected = smoothed(raw, 0, s.coarse);
    expect(rotations.map((e) => e['target']), everyElement('rect'));
    expect(
        rotations.map((e) => (e['rotation'] as num).toDouble()),
        pairwiseCompare(expected, (double a, double b) => (a - b).abs() < 1e-9,
            'close to'));
    final state = await readState(canvasUtil);
    final degrees = expected.fold<double>(0, (a, b) => a + b) * 180 / math.pi;
    expect(state['angle'], closeTo(degrees, 1e-6));
    if (!s.coarse) expect(state['angle'], closeTo(90, 1e-6));
    expect(state['angle'], greaterThan(45));
    expect(state['zoom'], 1);
  });

  e2eTest('double tap fires mouse:dblclick', (page, canvasUtil) async {
    final s = await enableGestures(page, canvasUtil);
    await tap(s.touch, const math.Point(300, 200));
    expect(await takeEvents(page), isEmpty);
    await tap(s.touch, const math.Point(302, 201));
    final events = await takeEvents(page);
    expect(
        events.map((e) => e['name']), ['mouse:dblclick', 'rect:mousedblclick']);
    expect(events.first['target'], 'rect');
    expect(events.first['eventType'], 'pointerup');
    expect(events.first['pointerType'], 'touch');
  });

  e2eTest('triple tap fires mouse:tripleclick', (page, canvasUtil) async {
    final s = await enableGestures(page, canvasUtil);
    for (var i = 0; i < 3; i++) {
      await tap(s.touch, const math.Point(300, 200));
    }
    final events = await takeEvents(page);
    expect(events.map((e) => e['name']), [
      'mouse:dblclick',
      'rect:mousedblclick',
      'mouse:tripleclick',
      'rect:mousetripleclick',
    ]);
  });

  e2eTest('taps further apart than maxRetain are not a double tap',
      (page, canvasUtil) async {
    final s = await enableGestures(page, canvasUtil);
    await tap(s.touch, const math.Point(100, 450));
    await Future<void>.delayed(const Duration(milliseconds: 500));
    await tap(s.touch, const math.Point(100, 450));
    expect(await takeEvents(page), isEmpty);
    await tap(s.touch, const math.Point(100, 450));
    final events = await takeEvents(page);
    expect(events.map((e) => e['name']), ['mouse:dblclick']);
    expect(events.single['target'], isNull);
  });
}
