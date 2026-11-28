// Port of vitest fake timers (`vi.useFakeTimers()`, backed by
// `@sinonjs/fake-timers`) for the code paths that go through
// `getFabricWindow()`: `requestAnimationFrame`, `cancelAnimationFrame`,
// `setTimeout`, `clearTimeout`.
//
// `install()` swaps the fabric env window for a fake JS object implementing
// those methods with a virtual clock; `uninstall()` restores the real env.
// Semantics follow sinon:
// * `requestAnimationFrame` fires at the next 16ms boundary of the virtual
//   clock (`16 - (now % 16)` ms later) with `performance.now()` (the clock)
//   as argument;
// * `advanceTimersByTime(ms)` runs, in `callAt` then creation order, every
//   timer due up to `now + ms` (including timers scheduled meanwhile);
// * `runAllTimers()` runs every pending timer (max 1000 loops);
// * `clearAllTimers()` drops every pending timer.

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:fabric_dart/src/env/index.dart';
import 'package:web/web.dart' as web;

class _FakeTimer {
  _FakeTimer(this.id, this.callAt, this.callback);
  final int id;
  final double callAt;
  final void Function() callback;
}

class FakeTimers {
  /// Virtual clock (ms since install), like sinon's `performance.now()`.
  double now = 0;
  int _nextId = 1;
  final List<_FakeTimer> _timers = <_FakeTimer>[];
  TFabricEnv? _savedEnv;

  /// Number of `requestAnimationFrame` calls (TS `vi.spyOn(window,
  /// 'requestAnimationFrame')`).
  int requestAnimationFrameCalls = 0;

  int get pendingTimers => _timers.length;

  int _add(double delay, void Function() callback) {
    final id = _nextId++;
    _timers.add(_FakeTimer(id, now + delay, callback));
    return id;
  }

  void _remove(int id) => _timers.removeWhere((t) => t.id == id);

  web.Window _createWindow() {
    final real = web.window as JSObject;
    final fake = JSObject();
    fake['requestAnimationFrame'] = ((JSFunction cb) {
      requestAnimationFrameCalls++;
      final delay = 16 - (now % 16);
      return _add(delay, () => cb.callAsFunction(null, now.toJS));
    }).toJS;
    fake['cancelAnimationFrame'] = ((JSNumber id) {
      _remove(id.toDartInt);
    }).toJS;
    fake['setTimeout'] = ((JSFunction handler, JSNumber? timeout) {
      final delay = timeout?.toDartDouble ?? 0;
      return _add(delay > 0 ? delay : 0, () => handler.callAsFunction());
    }).toJS;
    fake['clearTimeout'] = ((JSNumber? id) {
      if (id != null) _remove(id.toDartInt);
    }).toJS;
    for (final key in ['devicePixelRatio', 'Intl', 'document', 'navigator']) {
      fake[key] = real[key];
    }
    return fake as web.Window;
  }

  /// `vi.useFakeTimers()`.
  void install() {
    final env = getEnv();
    _savedEnv = env;
    setEnv(env.copyWith(window: _createWindow()));
  }

  /// `vi.useRealTimers()`.
  void uninstall() {
    final env = _savedEnv;
    if (env != null) setEnv(env);
    _savedEnv = null;
  }

  _FakeTimer? _first(double from, double to) {
    _FakeTimer? first;
    for (final t in _timers) {
      if (t.callAt < from || t.callAt > to) continue;
      if (first == null ||
          t.callAt < first.callAt ||
          (t.callAt == first.callAt && t.id < first.id)) {
        first = t;
      }
    }
    return first;
  }

  void _call(_FakeTimer timer) {
    _timers.remove(timer);
    now = timer.callAt;
    timer.callback();
  }

  /// `vi.advanceTimersByTime(ms)`.
  void advanceTimersByTime(num ms) {
    final tickTo = now + ms;
    var tickFrom = now;
    var timer = _first(tickFrom, tickTo);
    while (timer != null && tickFrom <= tickTo) {
      tickFrom = timer.callAt;
      _call(timer);
      timer = _first(tickFrom, tickTo);
    }
    now = tickTo;
  }

  /// `vi.runAllTimers()`.
  void runAllTimers() {
    for (var i = 0; i < 1000 && _timers.isNotEmpty; i++) {
      final timer = _first(double.negativeInfinity, double.infinity)!;
      _call(timer);
    }
  }

  /// `vi.clearAllTimers()`.
  void clearAllTimers() => _timers.clear();
}
