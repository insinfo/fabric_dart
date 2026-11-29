// Port of westures 1.1.1 core/src/Smoothable.js (MIT, Michael van der Kamp).
// See ../../LICENSE.
//
// PORT NOTE: the JS class smooths any data type (subclasses override
// `average`); the ported gestures (Pinch, Rotate, Pivotable) only smooth
// numbers, so the Dart class is typed on `double`. `average` can still be
// overridden. The JS symbol-keyed `[@@cascade]` / `[@@smooth]` members are
// library-private (`_cascade`, `_smooth`).

import 'package:web/web.dart' as web;

/// Determines whether to apply smoothing. Smoothing is on by default but turned
/// off if either:<br>
///  1. The user explicitly requests that it be turned off.<br>
///  2. The active pointer is not "coarse".<br>
///
/// @see {@link
/// https://developer.mozilla.org/en-US/docs/Web/API/Window/matchMedia}
///
/// @param {boolean} isRequested - Whether smoothing was requested by the user.
///
/// @returns {boolean} Whether to apply smoothing.
bool _smoothingIsApplicable(Object? isRequested) {
  if (isRequested == true) {
    try {
      return web.window.matchMedia('(pointer: coarse)').matches;
    } catch (e) {
      return true;
    }
  }
  return false;
}

/// A Smoothable datatype is one that is capable of smoothing out a series of
/// values as they come in, one at a time, providing a more consistent series. It
/// does this by creating some inertia in the values using a cascading average.
/// (For those who are interested in such things, this effectively means that it
/// provides a practical application of Zeno's Dichotomy).
///
/// @example
/// const x = new Smoothable({ identity: 1 });
/// const a = x.next(1);   // 1.0
/// const b = x.next(1.2); // 1.1
/// const c = x.next(0.9); // 1.0
/// const d = x.next(0.6); // 0.8
/// const e = x.next(1.2); // 1.0
/// const f = x.next(1.6); // 1.3
/// x.restart();
/// const g = x.next(0);   // 0.5
///
/// @param {Object} [options]
/// @param {boolean} [options.applySmoothing=true] Whether to apply smoothing to
/// the data.
/// @param {*} [options.identity=0] The identity value of this smoothable data.
class Smoothable {
  Smoothable([Map<String, dynamic>? options]) {
    final finalOptions = <String, dynamic>{
      ...Smoothable.DEFAULTS,
      ...?options,
    };

    if (_smoothingIsApplicable(finalOptions['applySmoothing'])) {
      next = _smooth;
    } else {
      next = (data) => data;
    }

    identity = (finalOptions['identity'] as num).toDouble();

    _cascade = identity;
  }

  static Map<String, dynamic> DEFAULTS = {
    'applySmoothing': true,
    'identity': 0,
  };

  /// The function through which smoothed emits are passed.
  ///
  /// @return {*} The smoothed out data.
  late double Function(double data) next;

  /// The "identity" value of the data that will be smoothed.
  ///
  /// @default 0
  late double identity;

  /// The cascading average of outgoing values.
  late double _cascade;

  /// Port helper (not in westures): read access to the JS `[@@cascade]`
  /// symbol member, for tests.
  double get cascade => _cascade;

  /// Restart the Smoothable gesture.
  void restart() {
    _cascade = identity;
  }

  /// Smooth out the outgoing data.
  double _smooth(double data) {
    final average = this.average(_cascade, data);
    _cascade = average;
    return average;
  }

  /// Average out two values, as part of the smoothing algorithm. Override this
  /// method if the data being smoothed is not a Number.
  ///
  /// @return {number} The average of 'a' and 'b'
  double average(double a, double b) {
    return (a + b) / 2;
  }
}
