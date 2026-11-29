/// Port of fabric.js `@fabricjs/westures-integration`
/// (`packages/westures-integration/src/index.ts`).
///
/// PORT NOTE: the npm dependency `westures` (1.1.1) is ported to Dart in
/// `westures/` (MIT, Michael van der Kamp — see `westures/LICENSE`), since the
/// package may not depend on JS libraries. `import wes from 'westures'` →
/// `westures/westures.dart`; the gesture classes used by this API (Region,
/// Gesture, Tap, Pinch, Rotate, Point2D) are re-exported.
///
/// PORT NOTE: Dart handlers have no `this`; the TS handlers declared with
/// `this: Canvas` take the canvas as first parameter. Register them with a
/// closure: `canvas.on('pinch', (e) => pinchEventHandler(canvas, e))`.
library;

import 'dart:js_interop';

import 'package:web/web.dart' as web;

import '../../canvas/canvas.dart';
import '../../observable.dart';
import '../../point.dart';
import '../../shapes/object/fabric_object.dart';
import '../../util/misc/radians_degrees_conversion.dart';
import 'westures/westures.dart' as wes;

export 'westures/westures.dart'
    show Region, Gesture, GestureHandler, Tap, Pinch, Rotate, Point2D;

/// TS `PinchEventData`: `{ centroid: XY, event: PointerEvent, phase: string,
/// type: 'pinch', scale: number, target: HTMLElement }`.
typedef PinchEventData = Map<String, dynamic>;

/// TS `RotateEventData`: `{ centroid: XY, event: PointerEvent, phase: string,
/// type: 'rotate', rotation: number, target: HTMLElement }`.
typedef RotateEventData = Map<String, dynamic>;

/// TS `TapEventData`: `{ centroid: XY, event: PointerEvent, phase: string,
/// type: 'tap', target: HTMLElement }`.
typedef TapEventData = Map<String, dynamic>;

/// Register this handler on canvas.on('pinch', pinchEventHandler);
/// To get an out of the box functionality for the pinch to zoom
///
/// TS `this: Canvas, { scale, target, scenePoint }: CanvasEvents['pinch']`.
void pinchEventHandler(Canvas canvas, FabricEvent options) {
  final scale = (options['scale'] as num).toDouble();
  final target = options['target'] as FabricObject?;
  final scenePoint = options['scenePoint'] as Point;
  if (target != null && identical(canvas.getActiveObject(), target)) {
    // if we are pinching on the active object, let's scale it
    target.scaleX *= scale;
    target.scaleY *= scale;
  } else {
    canvas.zoomToPoint(scenePoint, canvas.getZoom() * scale);
  }
}

/// TS `this: Canvas, { rotation, target }: CanvasEvents['rotate']`.
void rotateEventHandler(Canvas canvas, FabricEvent options) {
  final rotation = (options['rotation'] as num).toDouble();
  final target = options['target'] as FabricObject?;
  if (target != null && identical(canvas.getActiveObject(), target)) {
    target.rotate(target.angle + radiansToDegrees(rotation));
  }
}

wes.Tap tripleTapGesture(Canvas canvas) {
  return wes.Tap(
    canvas.upperCanvasEl,
    (TapEventData data) {
      final event = data['event'] as web.Event;
      canvas.fireEventFromPointerEvent(
        event,
        'mouse:tripleclick',
        'mousetripleclick',
      );
      event.preventDefault();
    },
    {
      'numTaps': 3,
      'maxRetain': 400,
    },
  );
}

wes.Tap doubleTapGesture(Canvas canvas) {
  return wes.Tap(
    canvas.upperCanvasEl,
    (TapEventData data) {
      final event = data['event'] as web.Event;
      canvas.fireEventFromPointerEvent(
        event,
        'mouse:dblclick',
        'mousedblclick',
      );
      event.preventDefault();
    },
    {
      'numTaps': 2,
      'maxRetain': 300,
    },
  );
}

wes.Pinch pinchGesture(Canvas canvas) {
  return wes.Pinch(
    canvas.upperCanvasEl,
    (PinchEventData data) {
      canvas.fireEventFromPointerEvent(
        data['event'] as web.Event,
        'pinch',
        'pinch',
        {'scale': data['scale']},
      );
    },
  );
}

wes.Rotate rotateGesture(Canvas canvas) {
  return wes.Rotate(
    canvas.upperCanvasEl,
    (RotateEventData data) {
      canvas.fireEventFromPointerEvent(
        data['event'] as web.Event,
        'rotate',
        'rotate',
        {'rotation': data['rotation']},
      );
    },
  );
}

/// TS `(el, ...args) => el.removeEventListener(...args)`.
void _removeEventListener(
  web.EventTarget? el,
  String type,
  JSFunction listener, [
  JSAny? options,
]) {
  if (options == null) {
    el!.removeEventListener(type, listener);
  } else {
    el!.removeEventListener(type, listener, options);
  }
}

/// TS `(el, ...args) => el.addEventListener(...args)`.
void _addEventListener(
  web.EventTarget? el,
  String type,
  JSFunction listener, [
  JSAny? options,
]) {
  if (options == null) {
    el!.addEventListener(type, listener);
  } else {
    el!.addEventListener(type, listener, options);
  }
}

/// Add a serie of gestures recognition on the canvas
void addGestures(Canvas canvas) {
  final canvasRegion = wes.Region(canvas.upperCanvasEl);
  canvas.addOrRemove(_removeEventListener);
  canvasRegion.addGesture(rotateGesture(canvas));
  canvasRegion.addGesture(pinchGesture(canvas));
  canvasRegion.addGesture(tripleTapGesture(canvas));
  canvasRegion.addGesture(doubleTapGesture(canvas));
  // add back events, excluding the click one
  canvas.addOrRemove(_addEventListener, true);
}
