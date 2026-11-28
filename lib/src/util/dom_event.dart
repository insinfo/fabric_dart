// Port of fabric.js `src/util/dom_event.ts`.

import 'dart:js_interop';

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
  final mouse = event as web.MouseEvent;
  return (clientX: mouse.clientX, clientY: mouse.clientY);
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

bool isTouchEvent(web.Event event) =>
    _touchEvents.contains(event.type) ||
    (event.isA<web.PointerEvent>() &&
        (event as web.PointerEvent).pointerType == 'touch');

void stopEvent(web.Event e) {
  e.preventDefault();
  e.stopPropagation();
}
