// Port of westures 1.1.1 core/src/Gesture.js (MIT, Michael van der Kamp).
// See ../../LICENSE.
//
// PORT NOTE: the data object handed to the handler (JS `{ centroid, event,
// phase, type, target, ...data }`) is a `Map<String, dynamic>` with the same
// keys, like the event objects of the fabric port. Gesture hooks return
// `Map<String, dynamic>?` (JS `?Object`). JS `this[hook](state)` dispatches
// through a `switch` in [Gesture.evaluateHook]. The JS
// `typeof type !== 'string'` TypeError is enforced by the Dart type system.

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

import 'constants.dart';
import 'state.dart';

/// Signature of the function handler of a [Gesture].
typedef GestureHandler = void Function(Map<String, dynamic> data);

int _gId = 0;

/// JS `event[k]` truthiness (`k` is one of [STATE_KEYS]).
bool _eventKey(web.Event? event, String key) {
  if (event == null) {
    // JS: `null[k]` → TypeError.
    throw StateError("Cannot read properties of null (reading '$key')");
  }
  final value = (event as JSObject).getProperty<JSAny?>(key.toJS);
  return value != null && value.dartify() == true;
}

/// The Gesture class that all gestures inherit from. A custom gesture class will
/// need to override some or all of the four phase "hooks": start, move, end, and
/// cancel.
///
/// @param {string} type - The name of the gesture.
/// @param {Element} element - The element to which to associate the gesture.
/// @param {Function} handler - The function handler to execute when a gesture
///    is recognized on the associated element.
/// @param {object} [options] - Generic gesture options
/// @param {westures-core.STATE_KEYS[]} [options.enableKeys=[]] - List of keys
/// which will enable the gesture. The gesture will not be recognized unless one
/// of these keys is pressed while the interaction occurs. If not specified or an
/// empty list, the gesture is treated as though the enable key is always down.
/// @param {westures-core.STATE_KEYS[]} [options.disableKeys=[]] - List of keys
/// which will disable the gesture. The gesture will not be recognized if one of
/// these keys is pressed while the interaction occurs. If not specified or an
/// empty list, the gesture is treated as though the disable key is never down.
/// @param {number} [options.minInputs=1] - The minimum number of pointers that
/// must be active for the gesture to be recognized. Uses >=.
/// @param {number} [options.maxInputs=Number.MAX_VALUE] - The maximum number of
/// pointers that may be active for the gesture to be recognized. Uses <=.
class Gesture {
  Gesture(this.type, this.element, this.handler,
      [Map<String, dynamic>? options])
      : id = 'gesture-$type-${_gId++}',
        options = <String, dynamic>{...Gesture.DEFAULTS, ...?options};

  static Map<String, dynamic> DEFAULTS = {
    'enableKeys': const <String>[],
    'disableKeys': const <String>[],
    'minInputs': 1,
    'maxInputs': double.maxFinite,
  };

  /// The name of the gesture. (e.g. 'pan' or 'tap' or 'pinch').
  String type;

  /// The unique identifier for each gesture. This allows for distinctions
  /// across instances of Gestures that are created on the fly (e.g.
  /// gesture-tap-1, gesture-tap-2).
  String id;

  /// The element to which to associate the gesture.
  web.HTMLElement element;

  /// The function handler to execute when the gesture is recognized on the
  /// associated element.
  GestureHandler handler;

  /// The options. Can usually be adjusted live, though be careful doing this.
  Map<String, dynamic> options;

  /// Determines whether this gesture is enabled.
  ///
  /// @param {westures-core.State} state - The input state object of the current
  /// region.
  ///
  /// @return {boolean} true if enabled, false otherwise.
  bool isEnabled(State state) {
    final count = state.active.length;
    final event = state.event;
    final enableKeys = (options['enableKeys'] as List).cast<String>(),
        disableKeys = (options['disableKeys'] as List).cast<String>(),
        minInputs = options['minInputs'] as num,
        maxInputs = options['maxInputs'] as num;

    return (minInputs <= count) &&
        (maxInputs >= count) &&
        (enableKeys.isEmpty || enableKeys.any((k) => _eventKey(event, k))) &&
        !disableKeys.any((k) => _eventKey(event, k));
  }

  /// Event hook for the start phase of a gesture.
  ///
  /// @return {?Object} Gesture is considered recognized if an Object is
  ///    returned.
  Map<String, dynamic>? start(State state) {
    return null;
  }

  /// Event hook for the move phase of a gesture.
  ///
  /// @return {?Object} Gesture is considered recognized if an Object is
  ///    returned.
  Map<String, dynamic>? move(State state) {
    return null;
  }

  /// Event hook for the end phase of a gesture.
  ///
  /// @return {?Object} Gesture is considered recognized if an Object is
  ///    returned.
  Map<String, dynamic>? end(State state) {
    return null;
  }

  /// Event hook for when an input is cancelled.
  ///
  /// @return {?Object} Gesture is considered recognized if an Object is
  ///    returned.
  Map<String, dynamic>? cancel(State state) {
    return null;
  }

  /// Evalutes the given gesture hook, and dispatches any data that is produced
  /// by calling [recognize].
  ///
  /// @param {string} hook - Must be one of 'start', 'move', 'end', or 'cancel'.
  /// @param {westures-core.State} state - The current State instance.
  void evaluateHook(String hook, State state) {
    final Map<String, dynamic>? data;
    switch (hook) {
      case START:
        data = start(state);
        break;
      case MOVE:
        data = move(state);
        break;
      case END:
        data = end(state);
        break;
      case CANCEL:
        data = cancel(state);
        break;
      default:
        // JS: `this[undefined]` is not a function → TypeError.
        throw ArgumentError.value(hook, 'hook', 'Unknown gesture hook');
    }
    if (data != null) {
      recognize(hook, state, data);
    }
  }

  /// Recognize a Gesture by calling the handler. Standardizes the way the
  /// handler is called so that classes extending Gesture can circumvent the
  /// evaluateHook approach but still provide results that have a common format.
  ///
  /// Note that the properties in the "data" object will receive priority when
  /// constructing the results. This can be used to override standard results
  /// such as the phase or the centroid.
  ///
  /// @param {string} hook - Must be one of 'start', 'move', 'end', or 'cancel'.
  /// @param {westures-core.State} state - current input state.
  /// @param {Object} data - Results data specific to the recognized gesture.
  void recognize(String hook, State state, Map<String, dynamic> data) {
    handler(<String, dynamic>{
      'centroid': state.centroid,
      'event': state.event,
      'phase': hook,
      'type': type,
      'target': element,
      ...data,
    });
  }
}
