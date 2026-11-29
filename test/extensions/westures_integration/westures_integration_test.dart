// NEW tests (no upstream spec): `@fabricjs/westures-integration` has no
// tests upstream. They cover the port of `packages/westures-integration/src/
// index.ts`: the pinch/rotate canvas handlers, the gesture factories and
// `addGestures` driven by synthetic touch `PointerEvent`s on the upper canvas.
@TestOn('browser')
library;

import 'dart:math' as math;

import 'package:fabric_dart/src/canvas/canvas.dart';
import 'package:fabric_dart/src/extensions/westures_integration/westures_integration.dart';
import 'package:fabric_dart/src/observable.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/shapes/rect.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

final bool coarse = web.window.matchMedia('(pointer: coarse)').matches;

/// The smoothed series westures emits for [values] (see smoothable.dart).
List<double> smoothed(List<double> values, double identity) {
  if (!coarse) return values;
  var cascade = identity;
  return [for (final v in values) cascade = (cascade + v) / 2];
}

void main() {
  late Canvas canvas;
  late Rect rect;

  setUp(() {
    canvas = Canvas(null, {
      'enableRetinaScaling': false,
      'width': 400,
      'height': 400,
      'renderOnAddRemove': false,
    });
    // 200x200 rect covering (100, 100) - (300, 300), center (200, 200)
    rect = Rect({
      'left': 200,
      'top': 200,
      'originX': 'center',
      'originY': 'center',
      'width': 200,
      'height': 200,
      'strokeWidth': 0,
    });
    canvas.add([rect]);
  });

  tearDown(() async {
    await canvas.dispose();
  });

  /// Viewport (client) coordinates of a canvas point.
  (double, double) client(num x, num y) {
    final r = canvas.upperCanvasEl.getBoundingClientRect();
    return (r.left + x, r.top + y);
  }

  web.PointerEvent send(String type, int id, num x, num y) {
    final (cx, cy) = client(x, y);
    final e = web.PointerEvent(
      type,
      web.PointerEventInit(
        bubbles: true,
        cancelable: true,
        composed: true,
        pointerId: id,
        pointerType: 'touch',
        isPrimary: id == 1,
        clientX: cx.round(),
        clientY: cy.round(),
      ),
    );
    canvas.upperCanvasEl.dispatchEvent(e);
    return e;
  }

  void tap(num x, num y) {
    send('pointerdown', 1, x, y);
    send('pointerup', 1, x, y);
  }

  group('pinchEventHandler', () {
    test('scales the active object when pinching on it', () {
      canvas.setActiveObject(rect);
      pinchEventHandler(
        canvas,
        FabricEvent({
          'scale': 1.5,
          'target': rect,
          'scenePoint': Point(200, 200),
        }),
      );
      expect(rect.scaleX, 1.5);
      expect(rect.scaleY, 1.5);
      expect(canvas.getZoom(), 1);
    });

    test('zooms to the scene point when the target is not active', () {
      pinchEventHandler(
        canvas,
        FabricEvent({
          'scale': 2,
          'target': rect,
          'scenePoint': Point(50, 80),
        }),
      );
      expect(rect.scaleX, 1);
      expect(canvas.getZoom(), 2);
      // zoomToPoint keeps the point fixed: vpt = [2, 0, 0, 2, -50, -80]
      expect(canvas.viewportTransform, [2, 0, 0, 2, -50, -80]);
    });

    test('zooms when there is no target', () {
      canvas.setActiveObject(rect);
      pinchEventHandler(
        canvas,
        FabricEvent({'scale': 0.5, 'scenePoint': Point(0, 0)}),
      );
      expect(canvas.getZoom(), 0.5);
      expect(rect.scaleX, 1);
    });
  });

  group('rotateEventHandler', () {
    test('rotates the active object (radians → degrees)', () {
      canvas.setActiveObject(rect);
      rect.rotate(10);
      rotateEventHandler(
        canvas,
        FabricEvent({'rotation': math.pi / 4, 'target': rect}),
      );
      expect(rect.angle, closeTo(55, 1e-9));
    });

    test('does nothing when the target is not the active object', () {
      rotateEventHandler(
        canvas,
        FabricEvent({'rotation': math.pi / 4, 'target': rect}),
      );
      expect(rect.angle, 0);
      canvas.setActiveObject(rect);
      rotateEventHandler(canvas, FabricEvent({'rotation': math.pi / 4}));
      expect(rect.angle, 0);
    });
  });

  group('gesture factories', () {
    test('options and element', () {
      final triple = tripleTapGesture(canvas);
      expect(triple.options['numTaps'], 3);
      expect(triple.options['maxRetain'], 400);
      expect(triple.options['maxDelay'], 300);
      expect(triple.options['tolerance'], 10);
      expect(identical(triple.element, canvas.upperCanvasEl), isTrue);
      final dbl = doubleTapGesture(canvas);
      expect(dbl.options['numTaps'], 2);
      expect(dbl.options['maxRetain'], 300);
      expect(pinchGesture(canvas).type, 'pinch');
      expect(pinchGesture(canvas).options['minInputs'], 2);
      expect(rotateGesture(canvas).type, 'rotate');
      expect(rotateGesture(canvas).options['minInputs'], 2);
    });
  });

  test('control: without addGestures a native dblclick fires mouse:dblclick',
      () {
    final fired = <String>[];
    canvas.on('mouse:dblclick', (_) => fired.add('mouse:dblclick'));
    canvas.upperCanvasEl.dispatchEvent(web.MouseEvent(
      'dblclick',
      web.MouseEventInit(detail: 2, bubbles: true, cancelable: true),
    ));
    expect(fired, ['mouse:dblclick']);
  });

  group('addGestures', () {
    late List<String> fired;

    setUp(() {
      fired = [];
      addGestures(canvas);
      for (final name in [
        'pinch',
        'rotate',
        'mouse:dblclick',
        'mouse:tripleclick',
      ]) {
        canvas.on(name, (_) => fired.add(name));
      }
      for (final name in [
        'pinch',
        'rotate',
        'mousedblclick',
        'mousetripleclick'
      ]) {
        rect.on(name, (_) => fired.add('rect:$name'));
      }
    });

    test('sets touch-action none on the upper canvas', () {
      expect(canvas.upperCanvasEl.style.touchAction, 'none');
    });

    test('native dblclick no longer reaches the canvas (forTouch)', () {
      canvas.upperCanvasEl.dispatchEvent(web.MouseEvent(
        'dblclick',
        web.MouseEventInit(detail: 2, bubbles: true, cancelable: true),
      ));
      expect(fired, isEmpty);
    });

    test('pinch on the active object fires pinch and scales it', () {
      final events = <FabricEvent>[];
      canvas.on('pinch', events.add);
      canvas.on('pinch', (e) => pinchEventHandler(canvas, e));
      canvas.setActiveObject(rect);
      send('pointerdown', 1, 150, 200);
      send('pointerdown', 2, 250, 200);
      send('pointermove', 2, 290, 200); // avg distance 50 → 70
      send('pointermove', 1, 110, 200); // avg distance 70 → 90
      send('pointerup', 1, 110, 200);
      send('pointerup', 2, 290, 200);
      expect(events, hasLength(2));
      final scales = smoothed([70 / 50, 90 / 70], 1);
      expect((events[0]['scale'] as num).toDouble(), closeTo(scales[0], 1e-9));
      expect((events[1]['scale'] as num).toDouble(), closeTo(scales[1], 1e-9));
      expect(identical(events[0]['target'], rect), isTrue);
      final scenePoint = events[1]['scenePoint'] as Point;
      expect(scenePoint.x, closeTo(110, 1));
      expect(scenePoint.y, closeTo(200, 1));
      expect(events[1]['e'], isA<web.PointerEvent>());
      expect(rect.scaleX, closeTo(scales[0] * scales[1], 1e-9));
      expect(rect.scaleY, closeTo(scales[0] * scales[1], 1e-9));
      if (!coarse) expect(rect.scaleX, closeTo(1.8, 1e-9));
      expect(canvas.getZoom(), 1);
      expect(fired.where((f) => f == 'rect:pinch'), hasLength(2));
      // rotate is emitted too (rotation 0 on a straight pinch)
      expect(fired.where((f) => f == 'rotate'), hasLength(2));
    });

    test('pinch outside of any object zooms the canvas', () {
      canvas.on('pinch', (e) => pinchEventHandler(canvas, e));
      send('pointerdown', 1, 20, 20);
      send('pointerdown', 2, 60, 20);
      send('pointermove', 2, 80, 20); // 20 → 30
      send('pointerup', 1, 20, 20);
      send('pointerup', 2, 80, 20);
      expect(canvas.getZoom(), closeTo(smoothed([1.5], 1).single, 1e-9));
      expect(rect.scaleX, 1);
    });

    test('rotate on the active object fires rotate and rotates it', () {
      final events = <FabricEvent>[];
      canvas.on('rotate', events.add);
      canvas.on('rotate', (e) => rotateEventHandler(canvas, e));
      canvas.setActiveObject(rect);
      // rotate the pair 90° clockwise around the rect center (200, 200)
      send('pointerdown', 1, 150, 200);
      send('pointerdown', 2, 250, 200);
      send('pointermove', 2, 200, 250);
      send('pointermove', 1, 200, 150);
      send('pointerup', 1, 200, 150);
      send('pointerup', 2, 200, 250);
      expect(events, hasLength(2));
      final rotations = smoothed([math.pi / 4, math.pi / 4], 0);
      expect((events[0]['rotation'] as num).toDouble(),
          closeTo(rotations[0], 1e-9));
      expect(identical(events[1]['target'], rect), isTrue);
      final degrees = (rotations[0] + rotations[1]) * 180 / math.pi;
      expect(rect.angle, closeTo(degrees, 1e-9));
      if (!coarse) expect(rect.angle, closeTo(90, 1e-9));
      expect(fired.where((f) => f == 'rect:rotate'), hasLength(2));
    });

    test('double tap fires mouse:dblclick on canvas and target', () {
      final events = <FabricEvent>[];
      canvas.on('mouse:dblclick', events.add);
      tap(200, 200);
      expect(events, isEmpty);
      tap(202, 200);
      expect(events, hasLength(1));
      expect(identical(events.single['target'], rect), isTrue);
      final e = events.single['e'] as web.PointerEvent;
      expect(e.type, 'pointerup');
      expect(e.defaultPrevented, isTrue);
      expect(fired, ['mouse:dblclick', 'rect:mousedblclick']);
    });

    test('triple tap fires mouse:tripleclick (after one dblclick)', () {
      tap(200, 200);
      tap(200, 200);
      tap(200, 200);
      expect(fired, [
        'mouse:dblclick',
        'rect:mousedblclick',
        'mouse:tripleclick',
        'rect:mousetripleclick',
      ]);
    });

    test('taps outside objects fire without target', () {
      final events = <FabricEvent>[];
      canvas.on('mouse:dblclick', events.add);
      tap(20, 20);
      tap(20, 20);
      expect(events, hasLength(1));
      expect(events.single['target'], isNull);
    });
  });
}
