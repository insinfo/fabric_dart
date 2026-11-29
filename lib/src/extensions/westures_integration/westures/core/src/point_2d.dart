// Port of westures 1.1.1 core/src/Point2D.js (MIT, Michael van der Kamp).
// See ../../LICENSE.

import 'dart:math' as math;

/// The Point2D class stores and operates on 2-dimensional points, represented as
/// x and y coordinates.
///
/// @param {number} [ x=0 ] - The x coordinate of the point.
/// @param {number} [ y=0 ] - The y coordinate of the point.
class Point2D {
  Point2D([this.x = 0, this.y = 0]);

  /// The x coordinate of the point.
  double x;

  /// The y coordinate of the point.
  double y;

  /// Calculates the angle between this point and the given point.
  ///
  /// @return {number} Radians along the unit circle where the projected
  /// point lies.
  double angleTo(Point2D point) {
    return math.atan2(point.y - y, point.x - x);
  }

  /// Determine the angle from the centroid to each of the points.
  List<double> anglesTo(List<Point2D> points) {
    return points.map(angleTo).toList();
  }

  /// Determine the average distance from this point to the provided array of
  /// points.
  ///
  /// @return {number} The average distance from this point to the provided
  ///    points.
  double averageDistanceTo(List<Point2D> points) {
    // JS: 0 / 0 is NaN for an empty list, as in Dart.
    return totalDistanceTo(points) / points.length;
  }

  /// Clone this point.
  Point2D clone() {
    return Point2D(x, y);
  }

  /// Calculates the distance between two points.
  ///
  /// @return {number} The distance between the two points, a.k.a. the
  ///    hypoteneuse.
  double distanceTo(Point2D point) {
    final dx = point.x - x, dy = point.y - y;
    // JS: Math.hypot(dx, dy)
    return math.sqrt(dx * dx + dy * dy);
  }

  /// Subtract the given point from this point.
  ///
  /// @return {westures-core.Point2D} A new Point2D, which is the result of (this
  /// - point).
  Point2D minus(Point2D point) {
    return Point2D(
      x - point.x,
      y - point.y,
    );
  }

  /// Return the summation of this point to the given point.
  ///
  /// @return {westures-core.Point2D} A new Point2D, which is the addition of the
  /// two points.
  Point2D plus(Point2D point) {
    return Point2D(
      x + point.x,
      y + point.y,
    );
  }

  /// Calculates the total distance from this point to an array of points.
  double totalDistanceTo(List<Point2D> points) {
    return points.fold<double>(0, (d, p) => d + distanceTo(p));
  }

  /// Calculates the centroid of a list of points.
  ///
  /// @return {westures-core.Point2D} The centroid of the provided points.
  static Point2D? centroid([List<Point2D> points = const []]) {
    if (points.isEmpty) return null;

    final total = Point2D.sum(points);
    total.x /= points.length;
    total.y /= points.length;
    return total;
  }

  /// Calculates the sum of the given points.
  ///
  /// @return {westures-core.Point2D} A new Point2D representing the sum of the
  /// given points.
  static Point2D sum([List<Point2D> points = const []]) {
    return points.fold<Point2D>(
      Point2D(0, 0),
      (total, pt) {
        total.x += pt.x;
        total.y += pt.y;
        return total;
      },
    );
  }

  @override
  String toString() => 'Point2D($x, $y)';
}
