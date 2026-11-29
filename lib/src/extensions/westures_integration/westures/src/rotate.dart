// Port of westures 1.1.1 src/Rotate.js (MIT, Michael van der Kamp).
// See ../LICENSE.

import 'package:web/web.dart' as web;

import '../core/core.dart';

/// Data returned when a Rotate is recognized.
///
/// JS `ReturnTypes.RotateData`: `BaseData & { rotation }` — in radians, the
/// change in angle since last emit.
typedef RotateData = Map<String, dynamic>;

/// A Rotate is defined as two inputs moving with a changing angle between them.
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
class Rotate extends Gesture {
  factory Rotate(web.HTMLElement element, GestureHandler handler,
      [Map<String, dynamic>? options]) {
    final opts = <String, dynamic>{...Rotate.DEFAULTS, ...?options};
    return Rotate._(element, handler, opts);
  }

  Rotate._(web.HTMLElement element, GestureHandler handler,
      Map<String, dynamic> options)
      : outgoing = Smoothable(options),
        super('rotate', element, handler, options);

  static const Map<String, dynamic> DEFAULTS = {
    'minInputs': 2,
  };

  /// Track the previous angles for each input.
  List<double> previousAngles = [];

  /// The outgoing data, with optional inertial smoothing.
  Smoothable outgoing;

  /// Restart the gesture for a new number of inputs.
  ///
  /// @param {State} state - current input state.
  void restart(State state) {
    previousAngles = state.centroid!.anglesTo(state.activePoints);
    outgoing.restart();
  }

  @override
  Map<String, dynamic>? start(State state) {
    restart(state);
    return null;
  }

  @override
  Map<String, dynamic>? move(State state) {
    final stagedAngles = state.centroid!.anglesTo(state.activePoints);
    var angle = 0.0;
    for (var index = 0; index < stagedAngles.length; index++) {
      // JS: `this.previousAngles[index]` is `undefined` (→ NaN) past the end.
      final previous =
          index < previousAngles.length ? previousAngles[index] : double.nan;
      angle += angularDifference(stagedAngles[index], previous);
    }
    previousAngles = stagedAngles;
    final rotation = angle / state.activePoints.length;
    return {'rotation': outgoing.next(rotation)};
  }

  @override
  Map<String, dynamic>? end(State state) {
    restart(state);
    return null;
  }

  @override
  Map<String, dynamic>? cancel(State state) {
    outgoing.restart();
    return null;
  }
}
