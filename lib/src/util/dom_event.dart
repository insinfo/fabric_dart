// Port of fabric.js `src/util/dom_event.ts`.

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

import '../point.dart';
import 'dom_misc.dart';

const List<String> _touchEvents = ['touchstart', 'touchmove', 'touchend'];

/// Returns the first changed touch (`web.Touch`) or the event itself
/// (`web.MouseEvent`). Both expose `clientX` / `clientY`.
({num clientX, num clientY}) _getTouchInfo(web.Event event) {
  if (event.isA<web.TouchEvent>()) {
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
  num read(String name) =>
      (obj.getProperty<JSAny?>(name.toJS).dartify() as num?) ?? double.nan;
  return (clientX: read('clientX'), clientY: read('clientY'));
}

/// TS: `getPointer(event: TPointerEvent): Point`
Point getPointer(web.Event event) {
  final target = event.target;
  final element = target != null && target.isA<web.Element>()
      ? target as web.Element
      : null;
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
