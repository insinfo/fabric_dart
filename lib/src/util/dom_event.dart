// Port of fabric.js `src/util/dom_event.ts`.

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

import '../point.dart';
import 'dom_misc.dart';

const List<String> _touchEvents = ['touchstart', 'touchmove', 'touchend'];

/// PERF: `isA<web.TouchEvent>()` / `isA<web.Element>()` look the constructor
/// up by name on `globalThis` on every call; these are looked up once and
/// tested with `instanceof` (the same test `isA` performs).
final JSFunction? _touchEventCtor =
    globalContext.getProperty<JSFunction?>('TouchEvent'.toJS);
final JSFunction? _elementCtor =
    globalContext.getProperty<JSFunction?>('Element'.toJS);

bool _instanceOf(JSAny? value, JSFunction? ctor) =>
    value != null && ctor != null && value.instanceof(ctor);

/// Reads the number property [name] of [obj] (`NaN` when missing).
double _readNumber(JSObject obj, String name) {
  final value = obj.getProperty<JSAny?>(name.toJS);
  if (value == null) {
    return double.nan;
  }
  // PERF: fast path for the usual number value (no generic `dartify`).
  if (value.typeofEquals('number')) {
    return (value as JSNumber).toDartDouble;
  }
  return ((value.dartify() as num?) ?? double.nan).toDouble();
}

/// Returns the first changed touch (`web.Touch`) or the event itself
/// (`web.MouseEvent`). Both expose `clientX` / `clientY`.
({num clientX, num clientY}) _getTouchInfo(web.Event event) {
  if (_instanceOf(event, _touchEventCtor)) {
    final touchProp = (event as web.TouchEvent).changedTouches;
    if (touchProp.length > 0) {
      final touch = touchProp.item(0)!;
      return (clientX: touch.clientX, clientY: touch.clientY);
    }
  }
  // PORT NOTE: read the properties dynamically: a generic `Event` (e.g. a
  // `drop`/`mouseenter` created with `createEvent('HTMLEvents')`) has no
  // `clientX`/`clientY`; in JS they read `undefined` and the pointer is `NaN`
  // instead of throwing a type error.
  final obj = event as JSObject;
  return (
    clientX: _readNumber(obj, 'clientX'),
    clientY: _readNumber(obj, 'clientY'),
  );
}

/// TS: `getPointer(event: TPointerEvent): Point`
Point getPointer(web.Event event) {
  final target = event.target;
  final element =
      _instanceOf(target, _elementCtor) ? target as web.Element : null;
  final scroll = getScrollLeftTop(element), evt = _getTouchInfo(event);
  return Point(evt.clientX + scroll.left, evt.clientY + scroll.top);
}

/// PORT NOTE: `type` is read dynamically: a partial event (e.g. a plain object
/// standing for a `TPointerEvent`) may lack it, and in JS it reads `undefined`
/// instead of throwing a type error.
bool isTouchEvent(web.Event event) =>
    _touchEvents.contains(
        (event as JSObject).getProperty<JSAny?>('type'.toJS).dartify()) ||
    (event.isA<web.PointerEvent>() &&
        (event as web.PointerEvent).pointerType == 'touch');

void stopEvent(web.Event e) {
  e.preventDefault();
  e.stopPropagation();
}
