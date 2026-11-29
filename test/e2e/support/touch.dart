// VM side of the e2e harness: real touch input emulated through CDP (see
// README.md, "Toque"). Playwright has no equivalent beyond
// `page.touchscreen.tap`; this is NOT a port of an upstream util.
//
// * [Touchscreen.enable] = `Emulation.setTouchEmulationEnabled` (what
//   Playwright's `hasTouch` / puppeteer's `DeviceViewport(hasTouch: true)`
//   do): the page gets touch events (`TouchEvent`, `ontouchstart`,
//   `navigator.maxTouchPoints`).
// * [Touchscreen.start]/[Touchscreen.move]/[Touchscreen.end] =
//   `Input.dispatchTouchEvent` with any number of fingers (multi-touch:
//   one [TouchFinger] per finger, stable `id`). The events go through the
//   browser input pipeline, so non-prevented touches produce native gestures
//   (scroll) honoring `touch-action`, like a real finger.
// * [Touchscreen.drag] = one finger: start, `steps` moves, end.
// * NOT used: `Input.synthesizeScrollGesture` with `gestureSourceType:
//   touch` only delivers touchstart/touchend to the page and never scrolls
//   (Chrome headless, checked also outside any `touch-action` element).
// * [TouchEventRecorder] records the touch events seen by `window` (bubble
//   phase, after the page's own listeners) with `defaultPrevented`.
@TestOn('vm')
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:puppeteer/protocol/input.dart' as pp_input;
import 'package:test/test.dart';

import 'page.dart';

/// One finger of a touch event (`id` must stay the same across the
/// start/move/end of the same finger).
class TouchFinger {
  const TouchFinger(this.id, this.point);
  final int id;
  final XY point;

  pp_input.TouchPoint _toCdp() =>
      pp_input.TouchPoint(x: point.x, y: point.y, id: id);
}

/// Real touch input on an [E2EPage] (see the library comment).
class Touchscreen {
  Touchscreen(this.page);
  final E2EPage page;

  pp_input.InputApi get _input => page.raw.devTools.input;

  final Map<int, XY> _active = {};

  /// Enables touch emulation (`Emulation.setTouchEmulationEnabled`).
  Future<void> enable({int maxTouchPoints = 5}) => page.raw.devTools.emulation
      .setTouchEmulationEnabled(true, maxTouchPoints: maxTouchPoints);

  List<pp_input.TouchPoint> get _activePoints => [
        for (final e in _active.entries) TouchFinger(e.key, e.value)._toCdp(),
      ];

  /// `touchStart` for [fingers] (fingers already down are kept).
  Future<void> start(List<TouchFinger> fingers) async {
    for (final f in fingers) {
      _active[f.id] = f.point;
    }
    await _input.dispatchTouchEvent('touchStart', _activePoints);
  }

  /// `touchMove`: moves [fingers] (the other active fingers stay put).
  Future<void> move(List<TouchFinger> fingers) async {
    for (final f in fingers) {
      if (!_active.containsKey(f.id)) {
        throw StateError('finger ${f.id} is not down');
      }
      _active[f.id] = f.point;
    }
    await _input.dispatchTouchEvent('touchMove', _activePoints);
  }

  /// `touchEnd`: lifts [ids] (default: every finger).
  Future<void> end([List<int>? ids]) async {
    final lifted = ids ?? _active.keys.toList();
    lifted.forEach(_active.remove);
    // CDP: touchEnd lists the points that remain down
    await _input.dispatchTouchEvent('touchEnd', _activePoints);
  }

  /// One finger drag from [from] to [to] in [steps] `touchMove`s
  /// ([stepDelay] between them, default one frame).
  Future<void> drag(XY from, XY to,
      {int steps = 10,
      Duration stepDelay = const Duration(milliseconds: 16),
      int id = 0}) async {
    await start([TouchFinger(id, from)]);
    for (var i = 1; i <= steps; i++) {
      await Future<void>.delayed(stepDelay);
      final t = i / steps;
      await move([
        TouchFinger(
            id,
            math.Point(
                from.x + (to.x - from.x) * t, from.y + (to.y - from.y) * t)),
      ]);
    }
    await Future<void>.delayed(stepDelay);
    await end([id]);
  }
}

/// A touch event seen by `window` (bubble phase).
class RecordedTouchEvent {
  RecordedTouchEvent(this.type, this.defaultPrevented, this.cancelable);
  final String type;
  final bool defaultPrevented;
  final bool cancelable;

  @override
  String toString() =>
      '$type(prevented: $defaultPrevented, cancelable: $cancelable)';
}

/// Records the touch events that reach `window` (passive bubble listeners,
/// so they run after the page's listeners and do not change scrolling).
class TouchEventRecorder {
  TouchEventRecorder(this.page);
  final E2EPage page;

  Future<void> install() => page.evaluate<void>('''() => {
    if (window.__touchLog) return;
    window.__touchLog = [];
    for (const type of ['touchstart', 'touchmove', 'touchend', 'touchcancel']) {
      window.addEventListener(type, (e) => window.__touchLog.push({
        type, defaultPrevented: e.defaultPrevented, cancelable: e.cancelable,
      }), { passive: true });
    }
  }''');

  /// Returns and clears the recorded events.
  Future<List<RecordedTouchEvent>> take() async {
    final raw = await page.evaluate<List<dynamic>>(
        '() => { const l = window.__touchLog || []; window.__touchLog = []; return l; }');
    return [
      for (final e in raw ?? const [])
        RecordedTouchEvent(e['type'] as String, e['defaultPrevented'] == true,
            e['cancelable'] == true),
    ];
  }
}

/// `window.scrollY`.
Future<num> scrollY(E2EPage page) async =>
    (await page.evaluate<num>('() => window.scrollY'))!;

/// Waits until `window.scrollY` stays the same for [stableFrames] animation
/// frames (native scroll is asynchronous) and returns it.
Future<num> waitScrollSettled(E2EPage page, {int stableFrames = 10}) async =>
    (await page.evaluate<num>('''(stableFrames) => new Promise((resolve) => {
      let last = window.scrollY, stable = 0;
      const tick = () => {
        if (window.scrollY === last) stable++; else { stable = 0; last = window.scrollY; }
        if (stable >= stableFrames) resolve(window.scrollY); else requestAnimationFrame(tick);
      };
      requestAnimationFrame(tick);
    })''', args: [stableFrames]))!;
