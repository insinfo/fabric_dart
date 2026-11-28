// Port of fabric.js `src/util/misc/vectors.ts`.
// ignore_for_file: non_constant_identifier_names

import 'dart:math' as math;

import '../../point.dart';
import '../../typedefs.dart';

final Point _unitVectorX = Point(1, 0);
final Point _zero = Point();

/// Rotates `vector` with `radians`
/// @param {Point} vector The vector to rotate (x and y)
/// @param {Number} radians The radians of the angle for the rotation
/// @return {Point} The new rotated point
Point rotateVector(Point vector, TRadian radians) => vector.rotate(radians);

/// Creates a vector from points represented as a point
///
/// @param {Point} from
/// @param {Point} to
/// @returns {Point} vector
Point createVector(XY from, XY to) => Point.fromXY(to).subtract(from);

/// return the magnitude of a vector
/// @return {number}
double magnitude(Point point) => point.distanceFrom(_zero);

/// Calculates the angle between 2 vectors
/// @param {Point} a
/// @param {Point} b
/// @returns the angle in radians from `a` to `b`
TRadian calcAngleBetweenVectors(Point a, Point b) =>
    math.atan2(crossProduct(a, b), dotProduct(a, b));

/// Calculates the angle between the x axis and the vector
/// @param {Point} v
/// @returns the angle in radians of `v`
TRadian calcVectorRotation(Point v) => calcAngleBetweenVectors(_unitVectorX, v);

/// @param {Point} v
/// @returns {Point} vector representing the unit vector pointing to the direction of `v`
Point getUnitVector(Point v) => v.eq(_zero) ? v : v.scalarDivide(magnitude(v));

/// @param {Point} v
/// @param {Boolean} [counterClockwise] the direction of the orthogonal vector, defaults to `true`
/// @returns {Point} the unit orthogonal vector
Point getOrthonormalVector(Point v, [bool counterClockwise = true]) =>
    getUnitVector(Point(-v.y, v.x).scalarMultiply(counterClockwise ? 1 : -1));

/// Cross product of two vectors in 2D
/// @param {Point} a
/// @param {Point} b
/// @returns {number} the magnitude of Z vector
double crossProduct(XY a, XY b) => a.x * b.y - a.y * b.x;

/// Dot product of two vectors in 2D
/// @param {Point} a
/// @param {Point} b
/// @returns {number}
double dotProduct(XY a, XY b) => a.x * b.x + a.y * b.y;

/// Checks if the vector is between two others. It is considered
/// to be inside when the vector to be tested is between the
/// initial vector and the final vector (included) in a counterclockwise direction.
/// @param {Point} t vector to be tested
/// @param {Point} a initial vector
/// @param {Point} b final vector
/// @returns {boolean} true if the vector is among the others
bool isBetweenVectors(Point t, Point a, Point b) {
  if (t.eq(a) || t.eq(b)) return true;
  final AxB = crossProduct(a, b),
      AxT = crossProduct(a, t),
      BxT = crossProduct(b, t);
  return AxB >= 0 ? AxT >= 0 && BxT <= 0 : !(AxT <= 0 && BxT >= 0);
}
