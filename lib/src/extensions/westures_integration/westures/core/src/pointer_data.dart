// Port of westures 1.1.1 core/src/PointerData.js (MIT, Michael van der Kamp).
// See ../../LICENSE.

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

import 'constants.dart';
import 'point_2d.dart';

/// @return {Event} The Event object which corresponds to the given identifier.
///    Contains clientX, clientY values.
///
/// PORT NOTE: returns `null` where JS `Array.find` returns `undefined` (a
/// TouchEvent whose `changedTouches` does not contain [identifier]); the JS
/// destructuring then throws a TypeError, mirrored by a [StateError] in
/// [PointerData].
JSObject? _getEventObject(web.Event event, int identifier) {
  final changedTouches =
      (event as JSObject).getProperty<JSAny?>('changedTouches'.toJS);
  if (changedTouches != null) {
    final touches = changedTouches as web.TouchList;
    for (var i = 0; i < touches.length; i++) {
      final touch = touches.item(i)!;
      if (touch.identifier == identifier) return touch;
    }
    return null;
  }
  return event;
}

/// JS `{ clientX } = obj` followed by `new Point2D(clientX)`: an `undefined`
/// coordinate (e.g. a `blur` event sent to `Region.cancel`) takes the
/// `Point2D` default parameter, 0.
double _coordinate(JSObject obj, String key) {
  final value = obj.getProperty<JSAny?>(key.toJS);
  if (value == null) return 0;
  return (value as JSNumber).toDartDouble;
}

/// Low-level storage of pointer data based on incoming data from an interaction
/// event.
///
/// @param {Event} event - The event object being wrapped.
/// @param {number} identifier - The index of touch if applicable
class PointerData {
  factory PointerData(web.Event event, int identifier) {
    final source = _getEventObject(event, identifier);
    if (source == null) {
      throw StateError(
        'No touch with identifier $identifier in ${event.type} changedTouches',
      );
    }
    return PointerData._(
      event,
      PHASE[event.type],
      DateTime.now().millisecondsSinceEpoch,
      Point2D(_coordinate(source, 'clientX'), _coordinate(source, 'clientY')),
    );
  }

  PointerData._(this.event, this.type, this.time, this.point);

  /// The original event object.
  final web.Event event;

  /// The type or 'phase' of this batch of pointer data. 'start' or 'move' or
  /// 'end' or 'cancel'
  ///
  /// PORT NOTE: `null` for events outside [PHASE] (JS `undefined`).
  final String? type;

  /// The timestamp of the event in milliseconds elapsed since January 1, 1970,
  /// 00:00:00 UTC.
  final int time;

  /// The (x,y) coordinate of the event, wrapped in a Point2D.
  final Point2D point;
}
