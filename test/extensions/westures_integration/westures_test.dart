// NEW tests (no upstream spec): westures 1.1.1 ships no tests in its npm
// package and `@fabricjs/westures-integration` has none, so these cover the
// Dart port of westures (lib/src/extensions/westures_integration/westures/)
// against the semantics of the JS sources: phases start/move/end/cancel,
// minInputs, smoothing, Tap counting (ended inputs, maxDelay, maxRetain,
// tolerance), Pinch scale and Rotate rotation, driven by synthetic
// `PointerEvent`s (pointerType 'touch') dispatched on a real element.
@TestOn('browser')
library;

import 'dart:math' as math;

import 'package:fabric_dart/src/extensions/westures_integration/westures/westures.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

/// Whether westures' `Smoothable` smooths in this browser
/// (`matchMedia('(pointer: coarse)')`, see smoothable.dart).
final bool coarse = web.window.matchMedia('(pointer: coarse)').matches;

web.PointerEvent pointer(
  String type,
  int id,
  num x,
  num y, {
  bool shiftKey = false,
}) {
  return web.PointerEvent(
    type,
    web.PointerEventInit(
      bubbles: true,
      cancelable: true,
      composed: true,
      pointerId: id,
      pointerType: 'touch',
      isPrimary: id == 1,
      clientX: x.toInt(),
      clientY: y.toInt(),
      shiftKey: shiftKey,
    ),
  );
}

void main() {
  late web.HTMLDivElement el;
  late List<Map<String, dynamic>> calls;

  void handler(Map<String, dynamic> data) => calls.add(data);

  web.PointerEvent send(String type, int id, num x, num y,
      {bool shiftKey = false, web.Element? target}) {
    final e = pointer(type, id, x, y, shiftKey: shiftKey);
    (target ?? el).dispatchEvent(e);
    return e;
  }

  void tap(int id, num x, num y) {
    send('pointerdown', id, x, y);
    send('pointerup', id, x, y);
  }

  setUp(() {
    calls = [];
    el = web.document.createElement('div') as web.HTMLDivElement;
    el.style.width = '400px';
    el.style.height = '400px';
    web.document.body!.append(el);
  });

  tearDown(() {
    el.remove();
  });

  group('Point2D', () {
    test('centroid, distances and angles', () {
      final points = [Point2D(0, 0), Point2D(4, 0), Point2D(4, 4)];
      final c = Point2D.centroid(points)!;
      expect(c.x, closeTo(8 / 3, 1e-12));
      expect(c.y, closeTo(4 / 3, 1e-12));
      expect(Point2D.centroid([]), isNull);
      expect(Point2D(0, 0).distanceTo(Point2D(3, 4)), 5);
      expect(Point2D(0, 0).totalDistanceTo([Point2D(3, 4), Point2D(0, 1)]), 6);
      expect(
          Point2D(0, 0).averageDistanceTo([Point2D(3, 4), Point2D(0, 1)]), 3);
      expect(Point2D(0, 0).angleTo(Point2D(0, 1)), math.pi / 2);
      expect(
          Point2D(1, 1).anglesTo([Point2D(2, 1), Point2D(0, 1)]), [0, math.pi]);
      final s = Point2D(1, 2).plus(Point2D(3, 4)).minus(Point2D(1, 1));
      expect([s.x, s.y], [3, 5]);
    });
  });

  group('utils', () {
    test('angularDifference keeps |c| <= PI', () {
      expect(angularDifference(-3 * math.pi / 4, math.pi),
          closeTo(math.pi / 4, 1e-12));
      expect(angularDifference(math.pi, -3 * math.pi / 4),
          closeTo(-math.pi / 4, 1e-12));
      expect(angularDifference(0.5, 0.25), 0.25);
    });
  });

  group('Smoothable', () {
    test('applySmoothing false passes the data through', () {
      final s = Smoothable({'applySmoothing': false, 'identity': 1});
      expect([s.next(1), s.next(1.2), s.next(0.9)], [1, 1.2, 0.9]);
    });

    test('cascading average (doc example) when the pointer is coarse', () {
      final s = Smoothable({'identity': 1});
      final out = <double>[1, 1.2, 0.9, 0.6, 1.2, 1.6].map(s.next).toList();
      if (coarse) {
        // JS doc: 1.0, 1.1, 1.0, 0.8, 1.0, 1.3 (rounded)
        expect(out[0], 1);
        expect(out[1], closeTo(1.1, 1e-9));
        expect(out[2], closeTo(1.0, 1e-9));
        expect(out[3], closeTo(0.8, 1e-9));
        expect(out[4], closeTo(1.0, 1e-9));
        expect(out[5], closeTo(1.3, 1e-9));
        s.restart();
        expect(s.next(0), 0.5);
      } else {
        // smoothingIsApplicable() is false on a fine pointer.
        expect(out, [1, 1.2, 0.9, 0.6, 1.2, 1.6]);
      }
    });
  });

  group('Gesture', () {
    test('defaults and unique ids', () {
      final a = Gesture('custom', el, handler);
      final b = Gesture('custom', el, handler);
      expect(a.options['minInputs'], 1);
      expect(a.options['maxInputs'], double.maxFinite);
      expect(a.options['enableKeys'], isEmpty);
      expect(a.options['disableKeys'], isEmpty);
      expect(a.id, startsWith('gesture-custom-'));
      expect(a.id, isNot(b.id));
    });

    test('Tap / Pinch / Rotate defaults', () {
      final t = Tap(el, handler);
      expect(t.type, 'tap');
      expect(t.options['numTaps'], 1);
      expect(t.options['maxDelay'], 300);
      expect(t.options['maxRetain'], 300);
      expect(t.options['minDelay'], 0);
      expect(t.options['tolerance'], 10);
      expect(t.options['minInputs'], 1);
      expect(Pinch(el, handler).options['minInputs'], 2);
      expect(Pinch(el, handler).outgoing.identity, 1);
      expect(Rotate(el, handler).options['minInputs'], 2);
      expect(Rotate(el, handler).outgoing.identity, 0);
    });
  });

  group('Region', () {
    test('addGesture sets touch-action and preventDefault on active input', () {
      final region = Region(el);
      region.addGesture(Tap(el, handler));
      expect(el.style.touchAction, 'none');
      final down = send('pointerdown', 1, 10, 10);
      expect(down.defaultPrevented, isTrue);
      expect(region.state.inputs, hasLength(1));
      expect(region.state.inputs.first.phase, 'start');
      final up = send('pointerup', 1, 10, 10);
      expect(up.defaultPrevented, isTrue);
      expect(region.state.hasNoInputs(), isTrue, reason: 'ended inputs clear');
      expect(region.activeGestures, isEmpty);
    });

    test('without active gestures the event is not prevented', () {
      final region = Region(el);
      region.addGesture(Pinch(el, handler));
      // one pointer: Pinch (minInputs 2) is only a potential gesture
      final down = send('pointerdown', 1, 10, 10);
      expect(down.defaultPrevented, isFalse);
      expect(region.potentialGestures, hasLength(1));
      expect(region.activeGestures, isEmpty);
      send('pointerup', 1, 10, 10);
    });

    test('gestures only run for inputs that started on their element', () {
      final child = web.document.createElement('div') as web.HTMLDivElement;
      el.append(child);
      final region = Region(el);
      region.addGesture(Tap(child, handler));
      tap(1, 5, 5); // on `el`, outside `child`
      expect(calls, isEmpty);
      send('pointerdown', 1, 5, 5, target: child);
      send('pointerup', 1, 5, 5, target: child);
      expect(calls, hasLength(1));
      expect(region.getGesturesByElement(child), hasLength(1));
      region.removeGesturesByElement(child);
      expect(region.gestures, isEmpty);
    });

    test('pointercancel (window cancel event) resets the state', () {
      final region = Region(el);
      final cancels = <String>[];
      region.addGesture(_PhaseRecorder(el, cancels));
      send('pointerdown', 1, 10, 10);
      send('pointermove', 1, 12, 10);
      send('pointercancel', 1, 12, 10);
      expect(cancels, ['start', 'move', 'cancel']);
      expect(region.state.hasNoInputs(), isTrue);
      expect(region.activeGestures, isEmpty);
      expect(region.potentialGestures, isEmpty);
    });

    test('enableKeys / disableKeys read the modifier keys of the event', () {
      final region = Region(el);
      region.addGesture(Tap(el, handler, {
        'enableKeys': ['shiftKey'],
      }));
      tap(1, 10, 10);
      expect(calls, isEmpty);
      send('pointerdown', 1, 10, 10, shiftKey: true);
      send('pointerup', 1, 10, 10, shiftKey: true);
      expect(calls, hasLength(1));
    });

    test('headless mode: no listeners, events sent to arbitrate', () {
      final region = Region(null, {'headless': true});
      expect(region.element, isNull);
      region.addGesture(Tap(el, handler));
      expect(el.style.touchAction, isNot('none'));
      tap(1, 10, 10); // dispatched on el: no listener
      expect(calls, isEmpty);
      final down = pointer('pointerdown', 1, 10, 10);
      el.dispatchEvent(down); // sets event.target
      region.arbitrate(down);
      final up = pointer('pointerup', 1, 10, 10);
      el.dispatchEvent(up);
      region.arbitrate(up);
      expect(calls, hasLength(1));
    });
  });

  group('Tap', () {
    test('single tap emits on end with the tap centroid', () {
      Region(el).addGesture(Tap(el, handler));
      send('pointerdown', 1, 10, 20);
      expect(calls, isEmpty);
      final up = send('pointerup', 1, 10, 20);
      expect(calls, hasLength(1));
      final data = calls.single;
      expect(data['type'], 'tap');
      expect(data['phase'], 'end');
      expect(identical(data['event'], up), isTrue);
      expect(identical(data['target'], el), isTrue);
      expect(data['x'], 10);
      expect(data['y'], 20);
      expect((data['centroid'] as Point2D).x, 10);
    });

    test('numTaps 2 needs two taps (taps are counted as ended inputs)', () {
      Region(el).addGesture(Tap(el, handler, {'numTaps': 2}));
      tap(1, 10, 10);
      expect(calls, isEmpty);
      tap(1, 14, 10);
      expect(calls, hasLength(1));
      expect(calls.single['x'], 12, reason: 'centroid of both taps');
      // used taps are cleared
      tap(1, 10, 10);
      expect(calls, hasLength(1));
    });

    test('two fingers lifted together count as two taps', () {
      Region(el).addGesture(Tap(el, handler, {'numTaps': 2}));
      send('pointerdown', 1, 10, 10);
      send('pointerdown', 2, 30, 10);
      send('pointerup', 1, 10, 10);
      expect(calls, isEmpty);
      send('pointerup', 2, 30, 10);
      expect(calls, hasLength(1));
      expect(calls.single['x'], 20);
    });

    test('double and triple taps on the same region', () {
      final doubles = <Map<String, dynamic>>[];
      final region = Region(el);
      region.addGesture(Tap(el, handler, {'numTaps': 3, 'maxRetain': 400}));
      region.addGesture(Tap(el, doubles.add, {'numTaps': 2}));
      tap(1, 10, 10);
      tap(1, 10, 10);
      expect(doubles, hasLength(1));
      expect(calls, isEmpty);
      tap(1, 10, 10);
      expect(calls, hasLength(1), reason: 'triple tap');
      expect(doubles, hasLength(1), reason: 'the 3rd tap is a new 1st tap');
    });

    test('moving more than tolerance is not a tap', () async {
      Region(el).addGesture(Tap(el, handler, {'maxRetain': 60}));
      send('pointerdown', 1, 10, 10);
      send('pointermove', 1, 25, 10);
      send('pointerup', 1, 25, 10);
      expect(calls, isEmpty);
      // westures keeps the rejected input in `taps` until maxRetain expires,
      // so an immediate valid tap makes 2 taps (≠ numTaps 1) and fails too.
      tap(1, 10, 10);
      expect(calls, isEmpty);
      await Future<void>.delayed(const Duration(milliseconds: 150));
      send('pointerdown', 1, 10, 10);
      send('pointermove', 1, 18, 10);
      send('pointerup', 1, 18, 10);
      expect(calls, hasLength(1), reason: '8px is within tolerance 10');
    });

    test('a press longer than maxDelay is not a tap', () async {
      Region(el).addGesture(Tap(el, handler, {'maxDelay': 50}));
      send('pointerdown', 1, 10, 10);
      await Future<void>.delayed(const Duration(milliseconds: 120));
      send('pointerup', 1, 10, 10);
      expect(calls, isEmpty);
    });

    test('taps older than maxRetain are discarded', () async {
      Region(el).addGesture(Tap(el, handler, {'numTaps': 2, 'maxRetain': 60}));
      tap(1, 10, 10);
      await Future<void>.delayed(const Duration(milliseconds: 150));
      tap(1, 10, 10);
      expect(calls, isEmpty);
      tap(1, 10, 10);
      expect(calls, hasLength(1));
    });
  });

  group('Pinch', () {
    test('scale is the ratio of the average distance to the centroid', () {
      Region(el).addGesture(Pinch(el, handler));
      send('pointerdown', 1, 100, 100);
      send('pointermove', 1, 100, 100);
      expect(calls, isEmpty, reason: 'minInputs 2');
      send('pointerdown', 2, 200, 100);
      expect(calls, isEmpty, reason: 'start does not emit');
      send('pointermove', 2, 300, 100); // distance 50 → 100
      send('pointermove', 1, 0, 100); // distance 100 → 150
      expect(calls, hasLength(2));
      expect(calls.map((c) => c['phase']), ['move', 'move']);
      expect(calls.map((c) => c['type']), ['pinch', 'pinch']);
      expect(calls.map((c) => c['distance']), [100, 150]);
      final scales = calls.map((c) => c['scale'] as double).toList();
      if (coarse) {
        expect(scales[0], closeTo(1.5, 1e-12)); // (1 + 2) / 2
        expect(scales[1], closeTo(1.5, 1e-12)); // (1.5 + 1.5) / 2
      } else {
        expect(scales[0], closeTo(2, 1e-12));
        expect(scales[1], closeTo(1.5, 1e-12));
      }
      final c = calls.last['centroid'] as Point2D;
      expect([c.x, c.y], [150, 100]);
      // lifting a finger restarts and disables the gesture (1 input left)
      send('pointerup', 2, 300, 100);
      send('pointermove', 1, 50, 100);
      expect(calls, hasLength(2));
    });
  });

  group('Rotate', () {
    test('rotation is the average angular delta around the centroid', () {
      Region(el).addGesture(Rotate(el, handler));
      send('pointerdown', 1, 100, 100);
      send('pointerdown', 2, 200, 100);
      // rotate the pair 90° clockwise (screen y down) around (150, 100)
      send('pointermove', 2, 150, 150);
      send('pointermove', 1, 150, 50);
      expect(calls, hasLength(2));
      final rotations = calls.map((c) => c['rotation'] as double).toList();
      if (coarse) {
        expect(rotations[0], closeTo(math.pi / 8, 1e-12));
        expect(rotations[1], closeTo(3 * math.pi / 16, 1e-12));
      } else {
        expect(rotations[0], closeTo(math.pi / 4, 1e-12));
        expect(rotations[1], closeTo(math.pi / 4, 1e-12));
        expect(rotations[0] + rotations[1], closeTo(math.pi / 2, 1e-12));
      }
      send('pointerup', 1, 150, 50);
      send('pointerup', 2, 150, 150);
    });

    test('counter-clockwise rotation is negative', () {
      Region(el).addGesture(Rotate(el, handler, {'applySmoothing': false}));
      send('pointerdown', 1, 100, 100);
      send('pointerdown', 2, 200, 100);
      send('pointermove', 2, 150, 50);
      send('pointermove', 1, 150, 150);
      final total =
          calls.fold<double>(0, (sum, c) => sum + (c['rotation'] as double));
      expect(total, closeTo(-math.pi / 2, 1e-12));
    });
  });

  group('Pivotable', () {
    test('restart uses the element center as pivot', () {
      final region = Region(el);
      final g = _TestPivotable(el, handler);
      region.addGesture(g);
      send('pointerdown', 1, 10, 10);
      final rect = el.getBoundingClientRect();
      expect(g.pivot!.x, rect.left + rect.width / 2);
      expect(g.pivot!.y, rect.top + rect.height / 2);
      expect(g.updates, 1);
      expect(g.type, 'pivotable');
      expect(g.options['deadzoneRadius'], 15);
      send('pointerup', 1, 10, 10);
    });

    test('dynamicPivot uses the centroid', () {
      final region = Region(el);
      final g = _TestPivotable(el, handler, {'dynamicPivot': true});
      region.addGesture(g);
      send('pointerdown', 1, 10, 30);
      expect([g.pivot!.x, g.pivot!.y], [10, 30]);
      expect(g.updates, 0);
      send('pointerup', 1, 10, 30);
    });
  });
}

/// Records the phase of every hook call (and emits it).
class _PhaseRecorder extends Gesture {
  _PhaseRecorder(web.HTMLElement element, this.phases)
      : super('recorder', element, (_) {});

  final List<String> phases;

  Map<String, dynamic> _record(String phase) {
    phases.add(phase);
    return {'phase': phase};
  }

  @override
  Map<String, dynamic>? start(State state) => _record('start');
  @override
  Map<String, dynamic>? move(State state) => _record('move');
  @override
  Map<String, dynamic>? end(State state) => _record('end');
  @override
  Map<String, dynamic>? cancel(State state) => _record('cancel');
}

class _TestPivotable extends Pivotable {
  _TestPivotable(web.HTMLElement element, GestureHandler handler,
      [Map<String, dynamic>? options])
      : super(null, element, handler, options);

  int updates = 0;

  @override
  void updatePrevious(State state) {
    updates++;
  }
}
