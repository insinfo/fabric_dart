// Port of westures 1.1.1 src/Tap.js (MIT, Michael van der Kamp).
// See ../LICENSE.

import 'package:web/web.dart' as web;

import '../core/core.dart';

/// Data returned when a Tap is recognized.
///
/// TS/JS `ReturnTypes.TapData`: `BaseData & { x: number, y: number }` —
/// x/y coordinate of tap point.
typedef TapData = Map<String, dynamic>;

/// A Tap is defined as a touchstart to touchend event in quick succession.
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
/// @param {number} [options.minInputs=1] - The minimum number of pointers that
/// must be active for the gesture to be recognized. Uses >=.
/// @param {number} [options.maxInputs=Number.MAX_VALUE] - The maximum number of
/// pointers that may be active for the gesture to be recognized. Uses <=.
/// @param {number} [options.minDelay=0] - The minimum delay between a touchstart
/// and touchend can be configured in milliseconds.
/// @param {number} [options.maxDelay=300] - The maximum delay between a
/// touchstart and touchend can be configured in milliseconds.
/// @param {number} [options.maxRetain=300] - The maximum time after a tap ends
/// before it is discarded can be configured in milliseconds. Useful for
/// multi-tap gestures, to allow things like slow "double clicks".
/// @param {number} [options.numTaps=1] - Number of taps to require.
/// @param {number} [options.tolerance=10] - The tolerance in pixels an input can
/// move before it will no longer be considered part of a tap.
class Tap extends Gesture {
  Tap(web.HTMLElement element, GestureHandler handler,
      [Map<String, dynamic>? options])
      : super('tap', element, handler,
            <String, dynamic>{...Tap.DEFAULTS, ...?options});

  static const Map<String, dynamic> DEFAULTS = {
    'minDelay': 0,
    'maxDelay': 300,
    'maxRetain': 300,
    'numTaps': 1,
    'tolerance': 10,
  };

  /// An array of inputs that have ended recently.
  List<Input> taps = [];

  @override
  Map<String, dynamic>? end(State state) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final minDelay = options['minDelay'] as num,
        maxDelay = options['maxDelay'] as num,
        maxRetain = options['maxRetain'] as num,
        numTaps = options['numTaps'] as num,
        tolerance = options['tolerance'] as num;

    // Save the recently ended inputs as taps.
    taps = [...taps, ...state.getInputsInPhase('end')].where((input) {
      final elapsed = input.elapsedTime;
      final tdiff = now - input.current.time;
      return elapsed <= maxDelay && elapsed >= minDelay && tdiff <= maxRetain;
    }).toList();

    // Validate the list of taps.
    if (taps.length != numTaps ||
        taps.any((i) => i.totalDistance() > tolerance)) {
      return null;
    }

    final centroid =
        Point2D.centroid(taps.map((i) => i.current.point).toList())!;
    taps = []; // Critical! Used taps need to be cleared!
    // JS `{ centroid, ...centroid }`
    return {'centroid': centroid, 'x': centroid.x, 'y': centroid.y};
  }
}
