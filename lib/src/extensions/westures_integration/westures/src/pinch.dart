// Port of westures 1.1.1 src/Pinch.js (MIT, Michael van der Kamp).
// See ../LICENSE.

import 'package:web/web.dart' as web;

import '../core/core.dart';

/// Data returned when a Pinch is recognized.
///
/// JS `ReturnTypes.PinchData`: `BaseData & { distance, scale }`:
/// `distance` - The average distance from an active input to the centroid;
/// `scale` - The proportional change in distance since last emit.
typedef PinchData = Map<String, dynamic>;

/// A Pinch is defined as two or more inputs moving either together or apart.
///
/// @param {Element} element - The element to which to associate the gesture.
/// @param {Function} handler - The function handler to execute when a gesture
/// is recognized on the associated element.
/// @param {object} [options] - Gesture customization options.
/// @param {westures-core.STATE_KEYS[]} [options.enableKeys=[]] - List of keys
/// which will enable the gesture. The gesture will not be recognized unless one
/// of these keys is pressed while the interaction occurs. If not specified or an
/// empty list, the gesture is treated as though the enable key is always down.
/// @param {westures-core.STATE_KEYS[]} [options.disableKeys=[]] - List of keys
/// which will disable the gesture. The gesture will not be recognized if one of
/// these keys is pressed while the interaction occurs. If not specified or an
/// empty list, the gesture is treated as though the disable key is never down.
/// @param {number} [options.minInputs=2] - The minimum number of pointers that
/// must be active for the gesture to be recognized. Uses >=.
/// @param {number} [options.maxInputs=Number.MAX_VALUE] - The maximum number of
/// pointers that may be active for the gesture to be recognized. Uses <=.
/// @param {boolean} [options.applySmoothing=true] - Whether to apply inertial
/// smoothing for systems with coarse pointers.
class Pinch extends Gesture {
  factory Pinch(web.HTMLElement element, GestureHandler handler,
      [Map<String, dynamic>? options]) {
    final opts = <String, dynamic>{...Pinch.DEFAULTS, ...?options};
    return Pinch._(element, handler, opts);
  }

  Pinch._(web.HTMLElement element, GestureHandler handler,
      Map<String, dynamic> options)
      : outgoing = Smoothable({...options, 'identity': 1}),
        super('pinch', element, handler, options);

  static const Map<String, dynamic> DEFAULTS = {
    'minInputs': 2,
  };

  /// The previous distance.
  double previous = 0;

  /// The outgoing data, with optional inertial smoothing.
  Smoothable outgoing;

  /// Initializes the gesture progress.
  ///
  /// @param {State} state - current input state.
  void restart(State state) {
    previous = state.centroid!.averageDistanceTo(state.activePoints);
    outgoing.restart();
  }

  @override
  Map<String, dynamic>? start(State state) {
    restart(state);
    return null;
  }

  @override
  Map<String, dynamic>? move(State state) {
    final distance = state.centroid!.averageDistanceTo(state.activePoints);
    final scale = distance / previous;
    previous = distance;
    return {'distance': distance, 'scale': outgoing.next(scale)};
  }

  @override
  Map<String, dynamic>? end(State state) {
    restart(state);
    return null;
  }

  @override
  Map<String, dynamic>? cancel(State state) {
    restart(state);
    return null;
  }
}
