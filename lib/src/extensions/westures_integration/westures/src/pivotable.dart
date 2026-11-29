// Port of westures 1.1.1 src/Pivotable.js (MIT, Michael van der Kamp).
// See ../LICENSE.
//
// PORT NOTE: in westures 1.1.1 Pivotable is the base of Pull and Swivel (not
// ported); Pinch and Rotate extend Gesture directly. It is ported for
// completeness of the gesture base classes and is not used by the fabric
// integration.

import 'package:web/web.dart' as web;

import '../core/core.dart';

/// Data returned when a Pivotable is recognized.
///
/// JS `ReturnTypes.SwivelData`: `BaseData & { rotation, pivot }` —
/// `rotation`: in radians, the change in angle since last emit;
/// `pivot`: the pivot point.
typedef SwivelData = Map<String, dynamic>;

/// A Pivotable is a single input rotating around a fixed point. The fixed point
/// is determined by the input's location at its 'start' phase.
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
/// @param {boolean} [options.applySmoothing=true] - Whether to apply inertial
/// smoothing for systems with coarse pointers.
/// @param {number} [options.deadzoneRadius=15] - The radius in pixels around the
/// start point in which to do nothing.
/// @param {Element} [options.dynamicPivot=false] - Normally the center point of
/// the gesture's element is used as the pivot. If this option is set, the
/// initial contact point with the element is used as the pivot instead.
///
/// PORT NOTE: abstract in Dart because [updatePrevious] is abstract (JS
/// throws when a subclass does not implement it). The JS default of the
/// first parameter (`type = 'pivotable'`, applied for `undefined`) is applied
/// for a `null` [type].
abstract class Pivotable extends Gesture {
  Pivotable(String? type, web.HTMLElement element, GestureHandler handler,
      [Map<String, dynamic>? options])
      : outgoing = Smoothable(options),
        super(type ?? 'pivotable', element, handler,
            <String, dynamic>{...Pivotable.DEFAULTS, ...?options});

  static const Map<String, dynamic> DEFAULTS = {
    'deadzoneRadius': 15,
    'dynamicPivot': false,
  };

  /// The pivot point of the pivotable.
  Point2D? pivot;

  /// The previous data.
  double previous = 0;

  /// The outgoing data.
  Smoothable outgoing;

  /// Determine the center point of the given element's bounding client
  /// rectangle.
  ///
  /// @return {westures-core.Point2D} - The center of the element's bounding
  /// client rectangle.
  static Point2D getClientCenter(web.Element element) {
    final rect = element.getBoundingClientRect();
    return Point2D(
      rect.left + (rect.width / 2),
      rect.top + (rect.height / 2),
    );
  }

  /// Updates the previous data. It will be called during the 'start' and 'end'
  /// phases, and should also be called during the 'move' phase implemented by
  /// the subclass.
  ///
  /// @param {State} state - the current input state.
  void updatePrevious(State state);

  /// Restart the given progress object using the given input object.
  ///
  /// @param {State} state - current input state.
  void restart(State state) {
    if (options['dynamicPivot'] == true) {
      pivot = state.centroid;
      previous = 0;
    } else {
      pivot = Pivotable.getClientCenter(element);
      updatePrevious(state);
    }
    outgoing.restart();
  }

  @override
  Map<String, dynamic>? start(State state) {
    restart(state);
    return null;
  }

  @override
  Map<String, dynamic>? end(State state) {
    if (state.active.isNotEmpty) {
      restart(state);
    } else {
      outgoing.restart();
    }
    return null;
  }

  @override
  Map<String, dynamic>? cancel(State state) {
    outgoing.restart();
    return null;
  }
}
