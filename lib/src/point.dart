// Port of fabric.js `src/Point.ts`.

import 'dart:math' as math;

import 'typedefs.dart';
import 'util/internals/js_compat.dart';
import 'util/misc/cos.dart';
import 'util/misc/sin.dart';

/// TS: `interface XY { x: number; y: number }`.
abstract interface class XY {
  abstract double x;
  abstract double y;
}

/// Adaptation of work of Kevin Lindsey(kevin@kevlindev.com)
class Point implements XY {
  /// TS: `new Point()` / `new Point(x, y)`.
  Point([num x = 0, num y = 0])
      : x = x.toDouble(),
        y = y.toDouble();

  /// TS: `new Point(point: XY)`.
  Point.fromXY(XY point)
      : x = point.x,
        y = point.y;

  @override
  double x;

  @override
  double y;

  /// Adds another point to this one and returns a new one with the sum
  /// @param {XY} that
  /// @return {Point} new Point instance with added values
  Point add(XY that) => Point(x + that.x, y + that.y);

  /// Adds another point to this one
  /// @param {XY} that
  /// @return {Point} thisArg
  /// @deprecated
  Point addEquals(XY that) {
    x += that.x;
    y += that.y;
    return this;
  }

  /// Adds value to this point and returns a new one
  /// @param {Number} scalar
  /// @return {Point} new Point with added value
  Point scalarAdd(num scalar) => Point(x + scalar, y + scalar);

  /// Adds value to this point
  /// @param {Number} scalar
  /// @return {Point} thisArg
  /// @deprecated
  Point scalarAddEquals(num scalar) {
    x += scalar;
    y += scalar;
    return this;
  }

  /// Subtracts another point from this point and returns a new one
  /// @param {XY} that
  /// @return {Point} new Point object with subtracted values
  Point subtract(XY that) => Point(x - that.x, y - that.y);

  /// Subtracts another point from this point
  /// @param {XY} that
  /// @return {Point} thisArg
  /// @deprecated
  Point subtractEquals(XY that) {
    x -= that.x;
    y -= that.y;
    return this;
  }

  /// Subtracts value from this point and returns a new one
  /// @param {Number} scalar
  /// @return {Point}
  Point scalarSubtract(num scalar) => Point(x - scalar, y - scalar);

  /// Subtracts value from this point
  /// @param {Number} scalar
  /// @return {Point} thisArg
  /// @deprecated
  Point scalarSubtractEquals(num scalar) {
    x -= scalar;
    y -= scalar;
    return this;
  }

  /// Multiplies this point by another value and returns a new one
  /// @param {XY} that
  /// @return {Point}
  Point multiply(XY that) => Point(x * that.x, y * that.y);

  /// Multiplies this point by a value and returns a new one
  /// @param {Number} scalar
  /// @return {Point}
  Point scalarMultiply(num scalar) => Point(x * scalar, y * scalar);

  /// Multiplies this point by a value
  /// @param {Number} scalar
  /// @return {Point} thisArg
  /// @deprecated
  Point scalarMultiplyEquals(num scalar) {
    x *= scalar;
    y *= scalar;
    return this;
  }

  /// Divides this point by another and returns a new one
  /// @param {XY} that
  /// @return {Point}
  Point divide(XY that) => Point(x / that.x, y / that.y);

  /// Divides this point by a value and returns a new one
  /// @param {Number} scalar
  /// @return {Point}
  Point scalarDivide(num scalar) => Point(x / scalar, y / scalar);

  /// Divides this point by a value
  /// @param {Number} scalar
  /// @return {Point} thisArg
  /// @deprecated
  Point scalarDivideEquals(num scalar) {
    x /= scalar;
    y /= scalar;
    return this;
  }

  /// Returns true if this point is equal to another one
  /// @param {XY} that
  /// @return {Boolean}
  bool eq(XY that) => x == that.x && y == that.y;

  /// Returns true if this point is less than another one
  /// @param {XY} that
  /// @return {Boolean}
  bool lt(XY that) => x < that.x && y < that.y;

  /// Returns true if this point is less than or equal to another one
  /// @param {XY} that
  /// @return {Boolean}
  bool lte(XY that) => x <= that.x && y <= that.y;

  /// Returns true if this point is greater another one
  /// @param {XY} that
  /// @return {Boolean}
  bool gt(XY that) => x > that.x && y > that.y;

  /// Returns true if this point is greater than or equal to another one
  /// @param {XY} that
  /// @return {Boolean}
  bool gte(XY that) => x >= that.x && y >= that.y;

  /// Returns new point which is the result of linear interpolation with this one and another one
  /// @param {XY} that
  /// @param {Number} t , position of interpolation, between 0 and 1 default 0.5
  /// @return {Point}
  Point lerp(XY that, [num t = 0.5]) {
    final tt = math.max(math.min(1, t), 0);
    return Point(x + (that.x - x) * tt, y + (that.y - y) * tt);
  }

  /// Returns distance from this point and another one
  /// @param {XY} that
  /// @return {Number}
  double distanceFrom(XY that) {
    final dx = x - that.x, dy = y - that.y;
    return math.sqrt(dx * dx + dy * dy);
  }

  /// Returns the point between this point and another one
  /// @param {XY} that
  /// @return {Point}
  Point midPointFrom(XY that) => lerp(that);

  /// Returns a new point which is the min of this and another one
  /// @param {XY} that
  /// @return {Point}
  Point min(XY that) => Point(math.min(x, that.x), math.min(y, that.y));

  /// Returns a new point which is the max of this and another one
  /// @param {XY} that
  /// @return {Point}
  Point max(XY that) => Point(math.max(x, that.x), math.max(y, that.y));

  /// Returns string representation of this point
  /// @return {String}
  @override
  String toString() => '${jsNumberToString(x)},${jsNumberToString(y)}';

  /// Sets x/y of this point
  /// @param {Number} x
  /// @param {Number} y
  Point setXY(num x, num y) {
    this.x = x.toDouble();
    this.y = y.toDouble();
    return this;
  }

  /// Sets x of this point
  /// @param {Number} x
  Point setX(num x) {
    this.x = x.toDouble();
    return this;
  }

  /// Sets y of this point
  /// @param {Number} y
  Point setY(num y) {
    this.y = y.toDouble();
    return this;
  }

  /// Sets x/y of this point from another point
  /// @param {XY} that
  Point setFromPoint(XY that) {
    x = that.x;
    y = that.y;
    return this;
  }

  /// Swaps x/y of this point and another point
  /// @param {XY} that
  void swap(XY that) {
    final x = this.x, y = this.y;
    this.x = that.x;
    this.y = that.y;
    that.x = x;
    that.y = y;
  }

  /// return a cloned instance of the point
  /// @return {Point}
  Point clone() => Point(x, y);

  /// Rotates `point` around `origin` with `radians`
  /// @param {XY} origin The origin of the rotation
  /// @param {TRadian} radians The radians of the angle for the rotation
  /// @return {Point} The new rotated point
  Point rotate(TRadian radians, [XY? origin]) {
    final o = origin ?? ZERO;
    // TODO benchmark and verify the add and subtract how much cost
    // and then in case early return if no origin is passed
    final sinus = sin(radians), cosinus = cos(radians);
    final p = subtract(o);
    final rotated = Point(
      p.x * cosinus - p.y * sinus,
      p.x * sinus + p.y * cosinus,
    );
    return rotated.add(o);
  }

  /// Apply transform t to point p
  /// @param  {TMat2D} t The transform
  /// @param  {Boolean} [ignoreOffset] Indicates that the offset should not be applied
  /// @return {Point} The transformed point
  Point transform(TMat2D t, [bool ignoreOffset = false]) {
    // PERF: each entry is read once into a local (fewer interceptor/bounds
    // checked list reads); same operations in the same order as the TS.
    final t0 = t[0], t1 = t[1], t2 = t[2], t3 = t[3];
    final x = this.x, y = this.y;
    if (ignoreOffset) {
      return Point(t0 * x + t2 * y + 0, t1 * x + t3 * y + 0);
    }
    return Point(t0 * x + t2 * y + t[4], t1 * x + t3 * y + t[5]);
  }
}

// ignore: non_constant_identifier_names
final Point ZERO = Point(0, 0);
