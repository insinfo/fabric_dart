// Port of fabric.js `src/canvas/canvas_gestures.mixin.ts`.
//
// PORT NOTE: in fabric.js this module is NOT imported by the core index: it
// patches `Canvas.prototype` (`Object.assign(Canvas.prototype, {...})`) only
// when explicitly imported, and it is meant to be driven by the external
// Event.js gesture library (which calls `_onGesture`, `_onDrag`,
// `_onOrientationChange`, `_onShake`, `_onLongPress` with `(e, self)`).
//
// Dart cannot patch a class prototype, so the methods are exposed as an
// opt-in extension ([CanvasGestures]) on [Canvas]: import this file to get
// them. The TS instance property `__gesturesParams` is stored in an
// [Expando] (extensions cannot declare fields). The Event.js `self` proxy
// object is any value exposing `gesture`, `scale` and `rotation`
// (a `Map<String, dynamic>` or a JS object).

// ignore_for_file: library_private_types_in_public_api

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

import '../constants.dart';
import '../controls/fire_event.dart';
import '../controls/scale.dart';
import '../util/misc/radians_degrees_conversion.dart';
import 'canvas.dart';

/// TS: `__gesturesParams: { e, self, target } | null`
class _GesturesParams {
  _GesturesParams({required this.e, required this.self, required this.target});

  final web.Event e;
  final Object? self;
  final Object? target;
}

final Expando<_GesturesParams> _gesturesParams =
    Expando<_GesturesParams>('__gesturesParams');

/// Reads `self[key]` from the Event.js proxy (Map or JS object).
Object? _selfProp(Object? self, String key) {
  if (self == null) return null;
  if (self is Map) return self[key];
  if (self is JSObject) {
    return self.getProperty<JSAny?>(key.toJS)?.dartify();
  }
  return null;
}

/// Adds support for multi-touch gestures using the Event.js library.
/// Fires the following custom events:
/// - touch:gesture
/// - touch:drag
/// - touch:orientation
/// - touch:shake
/// - touch:longpress
extension CanvasGestures on Canvas {
  /// TS: `__gesturesParams`
  _GesturesParams? get $$gesturesParams => _gesturesParams[this];
  set $$gesturesParams(_GesturesParams? value) => _gesturesParams[this] = value;

  /// Method that defines actions when an Event.js gesture is detected on an object. Currently only supports
  /// 2 finger gestures.
  /// @param {Event} e Event object by Event.js
  /// @param {Event} self Event proxy object by Event.js
  void $$onTransformGesture(web.Event e, Object? self) {
    final touches = e.isA<web.TouchEvent>()
        ? (e as web.TouchEvent).touches.length
        : null;
    if (isDrawingMode ||
        touches == null ||
        touches != 2 ||
        'gesture' != _selfProp(self, 'gesture')) {
      return;
    }

    final target = findTarget(e).target;
    if (target != null) {
      $$gesturesParams = _GesturesParams(
        e: e,
        self: self,
        target: target,
      );

      $$gesturesRenderer();
    }

    fire('touch:gesture', <String, dynamic>{
      'target': target,
      'e': e,
      'self': self,
    });
  }

  void $$gesturesRenderer() {
    final params = $$gesturesParams;
    final t = $currentTransform;
    if (params == null || t == null) {
      return;
    }

    final self = params.self;
    final e = params.e;

    t.action = SCALE;
    t.originX = t.originY = CENTER;

    $scaleObjectBy(
      (_selfProp(self, 'scale') as num?)?.toDouble() ?? 1,
      e,
    );

    final rotation = (_selfProp(self, 'rotation') as num?)?.toDouble() ?? 0;
    if (rotation != 0) {
      t.action = ROTATE;
      $rotateObjectByAngle(rotation, e);
    }

    requestRenderAll();

    t.action = 'drag';
  }

  /// Method that defines actions when an Event.js drag is detected.
  ///
  /// @param {Event} e Event object by Event.js
  /// @param {Event} self Event proxy object by Event.js
  void $$onDrag(web.Event e, Object? self) {
    fire('touch:drag', <String, dynamic>{
      'e': e,
      'self': self,
    });
  }

  /// Method that defines actions when an Event.js orientation event is detected.
  ///
  /// @param {Event} e Event object by Event.js
  /// @param {Event} self Event proxy object by Event.js
  void $$onOrientationChange(web.Event e, Object? self) {
    fire('touch:orientation', <String, dynamic>{
      'e': e,
      'self': self,
    });
  }

  /// Method that defines actions when an Event.js shake event is detected.
  ///
  /// @param {Event} e Event object by Event.js
  /// @param {Event} self Event proxy object by Event.js
  void $$onShake(web.Event e, Object? self) {
    fire('touch:shake', <String, dynamic>{
      'e': e,
      'self': self,
    });
  }

  /// Method that defines actions when an Event.js longpress event is detected.
  ///
  /// @param {Event} e Event object by Event.js
  /// @param {Event} self Event proxy object by Event.js
  void $$onLongPress(web.Event e, Object? self) {
    fire('touch:longpress', <String, dynamic>{
      'e': e,
      'self': self,
    });
  }

  /// @private
  /// @param {Event} [e] Event object fired on Event.js gesture
  /// @param {Event} [self] Inner Event object
  void $onGesture(web.Event e, Object? self) {
    $$onTransformGesture(e, self);
  }

  /// @private
  /// @param {Event} [e] Event object fired on Event.js drag
  /// @param {Event} [self] Inner Event object
  void $onDrag(web.Event e, Object? self) {
    $$onDrag(e, self);
  }

  /// Scales an object by a factor
  /// @param {Number} s The scale factor to apply to the current scale level
  /// @param {Event} e Event object by Event.js
  bool $scaleObjectBy(double s, web.Event e) {
    final t = $currentTransform!;
    final target = t.target;
    t.gestureScale = s;
    target.$scaling = true;
    return scalingEqually(e, t, 0, 0);
  }

  /// Rotates object by an angle
  /// @param {Number} curAngle The angle of rotation in degrees
  /// @param {Event} e Event object by Event.js
  void $rotateObjectByAngle(double curAngle, web.Event e) {
    final t = $currentTransform!;

    if (t.target.get('lockRotation') == true) {
      return;
    }
    t.target.rotate(radiansToDegrees(degreesToRadians(curAngle) + t.theta));
    fireEvent(ROTATING, <String, dynamic>{
      'target': t.target,
      'e': e,
      'transform': t,
    });
  }

  /// @private
  /// @param {Event} [e] Event object fired on Event.js orientation change
  /// @param {Event} [self] Inner Event object
  void $onOrientationChange(web.Event e, Object? self) {
    $$onOrientationChange(e, self);
  }

  /// @private
  /// @param {Event} [e] Event object fired on Event.js shake
  /// @param {Event} [self] Inner Event object
  void $onShake(web.Event e, Object? self) {
    $$onShake(e, self);
  }

  /// @private
  /// @param {Event} [e] Event object fired on Event.js shake
  /// @param {Event} [self] Inner Event object
  void $onLongPress(web.Event e, Object? self) {
    $$onLongPress(e, self);
  }
}
