// Port of westures 1.1.1 core/src/utils.js (MIT, Michael van der Kamp).
// See ../../LICENSE.

import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:math' as math;

import 'package:web/web.dart' as web;

const double _PI_2 = 2 * math.pi;
const double _PI_NVE = -math.pi;

/// Helper function to regulate angular differences, so they don't jump from 0 to
/// 2 * PI or vice versa.
///
/// @param {number} a - Angle in radians.
/// @param {number} b - Angle in radians.
///
/// @return {number} c, given by: c = a - b such that |c| < PI
double angularDifference(double a, double b) {
  var diff = a - b;
  if (diff < _PI_NVE) {
    diff += _PI_2;
  } else if (diff > math.pi) {
    diff -= _PI_2;
  }
  return diff;
}

/// In case event.composedPath() is not available.
///
/// @return {Element[]} The elements along the composed path of the event.
List<web.EventTarget> getPropagationPath(web.Event event) {
  if ((event as JSObject).has('composedPath')) {
    return event.composedPath().toDart;
  }

  final path = <web.EventTarget>[];
  for (var node = event.target as web.Node?;
      node != null && !sameJsObject(node, web.document);
      node = node.parentNode) {
    path.add(node);
  }
  path.add(web.document);
  path.add(web.window);

  return path;
}

/// JS `set.filter(predicate)` over a `Set`, keeping insertion order.
Set<T> setFilter<T>(Set<T> set, bool Function(T element) predicate) {
  final result = <T>{};
  for (final element in set) {
    if (predicate(element)) {
      result.add(element);
    }
  }
  return result;
}

/// Elements of [left] that are not in [right].
Set<T> setDifference<T>(Set<T> left, Set<T> right) {
  return setFilter(left, (element) => !right.contains(element));
}

/// Port helper (not in westures): JS `===` between two DOM objects (used for
/// the `WeakSet.has(element)` / `gesture.element === element` checks).
bool sameJsObject(JSAny? a, JSAny? b) => a.strictEquals(b).toDart;
