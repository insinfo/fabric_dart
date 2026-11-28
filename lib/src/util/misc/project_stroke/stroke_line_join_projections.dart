// Port of fabric.js `src/util/misc/projectStroke/StrokeLineJoinProjections.ts`.
// ignore_for_file: non_constant_identifier_names

import 'dart:math' as math;

import '../../../constants.dart';
import '../../../point.dart';
import '../../../typedefs.dart';
import '../radians_degrees_conversion.dart';
import '../vectors.dart';
import 'stroke_projections_base.dart';
import 'types.dart';

final Point _zeroVector = Point();

double _sq(double v) => v * v;

/// class in charge of finding projections for each type of line join
/// @see [Closed path projections at #8344](https://github.com/fabricjs/fabric.js/pull/8344#2-closed-path)
///
/// - MDN:
///   - https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/lineJoin
///   - https://developer.mozilla.org/en-US/docs/Web/SVG/Attribute/stroke-linejoin
/// - Spec: https://svgwg.org/svg2-draft/painting.html#StrokeLinejoinProperty
/// - Playground to understand how the line joins works: https://hypertolosana.github.io/efficient-webgl-stroking/index.html
/// - View the calculated projections for each of the control points: https://codesandbox.io/s/project-stroke-points-with-context-to-trace-b8jc4j?file=/src/index.js
///
class StrokeLineJoinProjections extends StrokeProjectionsBase {
  StrokeLineJoinProjections(
      XY A, XY B, XY C, TProjectStrokeOnPointsOptions options)
      : A = Point.fromXY(A),
        B = Point.fromXY(B),
        C = Point.fromXY(C),
        super(options) {
    AB = createSideVector(this.A, this.B);
    AC = createSideVector(this.A, this.C);
    alpha = calcAngleBetweenVectors(AB, AC);
    bisector = getUnitVector(
      // if AC is also the zero vector nothing will be projected
      // in that case the next point will handle the projection
      rotateVector(AB.eq(_zeroVector) ? AC : AB, alpha / 2),
    );
  }

  /// The point being projected (the angle ∠BAC)
  Point A;

  /// The point before A
  Point B;

  /// The point after A
  Point C;

  /// The AB vector
  late Point AB;

  /// The AC vector
  late Point AC;

  /// The angle of A (∠BAC)
  late TRadian alpha;

  /// The bisector of A (∠BAC)
  late Point bisector;

  static double getOrthogonalRotationFactor(Point vector1, [Point? vector2]) {
    final angle = vector2 != null
        ? calcAngleBetweenVectors(vector1, vector2)
        : calcVectorRotation(vector1);
    return angle.abs() < halfPI ? -1 : 1;
  }

  @override
  Point calcOrthogonalProjection(Point from, Point to, [double? magnitude]) {
    final m = magnitude ?? strokeProjectionMagnitude;
    final vector = createSideVector(from, to);
    final orthogonalProjection = getOrthonormalVector(vector);
    final correctSide = StrokeLineJoinProjections.getOrthogonalRotationFactor(
      orthogonalProjection,
      bisector,
    );
    return scaleUnitVector(orthogonalProjection, m * correctSide);
  }

  /// BEVEL
  /// Calculation: the projection points are formed by the vector orthogonal to the vertex.
  ///
  /// @see https://github.com/fabricjs/fabric.js/pull/8344#2-2-bevel
  List<Point> projectBevel() {
    final projections = <Point>[];
    // if `alpha` equals 0 or 2*PI, the projections are the same for `B` and `C`
    for (final to in (alpha.remainder(twoMathPi) == 0 ? [B] : [B, C])) {
      projections.add(projectOrthogonally(A, to));
      projections.add(projectOrthogonally(A, to, -strokeProjectionMagnitude));
    }
    return projections;
  }

  /// MITER
  /// Calculation: the corner is formed by extending the outer edges of the stroke
  /// at the tangents of the path segments until they intersect.
  ///
  /// @see https://github.com/fabricjs/fabric.js/pull/8344#2-1-miter
  List<Point> projectMiter() {
    final projections = <Point>[],
        alpha = this.alpha.abs(),
        hypotUnitScalar = 1 / math.sin(alpha / 2),
        miterVector = scaleUnitVector(
          bisector,
          -strokeProjectionMagnitude * hypotUnitScalar,
        );

    // When two line segments meet at a sharp angle, it is possible for the join to extend,
    // far beyond the thickness of the line stroking the path. The stroke-miterlimit imposes
    // a limit on the extent of the line join.
    // MDN: https://developer.mozilla.org/en-US/docs/Web/SVG/Attribute/stroke-miterlimit
    // When the stroke is uniform, scaling changes the arrangement of points, this changes the miter-limit
    final strokeMiterLimit = options.strokeUniform
        ? magnitude(scaleUnitVector(bisector, options.strokeMiterLimit))
        : options.strokeMiterLimit;

    if (magnitude(miterVector) / strokeProjectionMagnitude <=
        strokeMiterLimit) {
      projections.add(applySkew(A.add(miterVector)));
    }
    /* when the miter-limit is reached, the stroke line join becomes of type bevel.
      We always need two orthogonal projections which are basically bevel-type projections,
      so regardless of whether the miter-limit was reached or not, we include these projections.
    */
    projections.addAll(projectBevel());

    return projections;
  }

  /// ROUND (without skew)
  /// Calculation: the projections are the two vectors parallel to X and Y axes
  ///
  /// @see https://github.com/fabricjs/fabric.js/pull/8344#2-3-1-round-without-skew
  List<Point> _projectRoundNoSkew(Point startCircle, Point endCircle) {
    final projections = <Point>[],
        // correctSide is used to only consider projecting for the outer side
        correctSide = Point(
          StrokeLineJoinProjections.getOrthogonalRotationFactor(bisector),
          StrokeLineJoinProjections.getOrthogonalRotationFactor(
            Point(bisector.y, bisector.x),
          ),
        ),
        radiusOnAxisX = Point(1, 0)
            .scalarMultiply(strokeProjectionMagnitude)
            .multiply(strokeUniformScalar)
            .multiply(correctSide),
        radiusOnAxisY = Point(0, 1)
            .scalarMultiply(strokeProjectionMagnitude)
            .multiply(strokeUniformScalar)
            .multiply(correctSide);

    for (final vector in [radiusOnAxisX, radiusOnAxisY]) {
      if (isBetweenVectors(vector, startCircle, endCircle)) {
        projections.add(A.add(vector));
      }
    }
    return projections;
  }

  /// ROUND (with skew)
  /// Calculation: the projections are the points furthest from the vertex in
  /// the direction of the X and Y axes after distortion.
  ///
  /// @see https://github.com/fabricjs/fabric.js/pull/8344#2-3-2-round-skew
  List<Point> _projectRoundWithSkew(Point startCircle, Point endCircle) {
    final projections = <Point>[];

    final skewX = options.skewX,
        skewY = options.skewY,
        scaleX = options.scaleX,
        scaleY = options.scaleY,
        strokeUniform = options.strokeUniform,
        shearing = Point(
          math.tan(degreesToRadians(skewX)),
          math.tan(degreesToRadians(skewY)),
        );
    // The points furthest from the vertex in the direction of the X and Y axes after distortion
    final circleRadius = strokeProjectionMagnitude,
        newY = strokeUniform
            ? circleRadius /
                scaleY /
                math.sqrt(
                    1 / _sq(scaleY) + (1 / _sq(scaleX)) * _sq(shearing.y))
            : circleRadius / math.sqrt(1 + _sq(shearing.y)),
        furthestY = Point(
          // Safe guard due to floating point precision. In some situations the square root
          // was returning NaN because of a negative number close to zero.
          math.sqrt(math.max(_sq(circleRadius) - _sq(newY), 0)),
          newY,
        ),
        newX = strokeUniform
            ? circleRadius /
                math.sqrt(
                  1 +
                      (_sq(shearing.x) * _sq(1 / scaleY)) /
                          _sq(1 / scaleX +
                              (1 / scaleX) * shearing.x * shearing.y),
                )
            : circleRadius /
                math.sqrt(1 +
                    _sq(shearing.x) / _sq(1 + shearing.x * shearing.y)),
        furthestX = Point(
          newX,
          math.sqrt(math.max(_sq(circleRadius) - _sq(newX), 0)),
        );

    [
      furthestX,
      furthestX.scalarMultiply(-1),
      furthestY,
      furthestY.scalarMultiply(-1),
    ]
        // We need to skew the vector here as this information is used to check if
        // it is between the start and end of the circle segment
        .map((vector) => applySkew(
              strokeUniform ? vector.multiply(strokeUniformScalar) : vector,
            ))
        .forEach((vector) {
      if (isBetweenVectors(vector, startCircle, endCircle)) {
        projections.add(applySkew(A).add(vector));
      }
    });

    return projections;
  }

  List<Point> projectRound() {
    final projections = <Point>[];
    /* Include the start and end points of the circle segment, so that only
      the projections contained within it are included */
    // add the orthogonal projections (start and end points of circle segment)
    projections.addAll(projectBevel());
    // let's determines which one of the orthogonal projection is the beginning and end of the circle segment.
    // when `alpha` equals 0 or 2*PI, we have a straight line, so the way to find the start/end is different.
    final isStraightLine = alpha.remainder(twoMathPi) == 0,
        // change the origin of the projections to point A
        // so that the cross product calculation is correct
        newOrigin = applySkew(A),
        proj0 = projections[isStraightLine ? 0 : 2].subtract(newOrigin),
        proj1 = projections[isStraightLine ? 1 : 0].subtract(newOrigin),
        // when `isStraightLine` === true, we compare with the vector opposite AB, otherwise we compare with the bisector.
        comparisonVector = isStraightLine
            ? applySkew(AB.scalarMultiply(-1))
            : applySkew(
                bisector.multiply(strokeUniformScalar).scalarMultiply(-1),
              ),
        // the beginning of the circle segment is always to the right of the comparison vector (cross product > 0)
        isProj0Start = crossProduct(proj0, comparisonVector) > 0,
        startCircle = isProj0Start ? proj0 : proj1,
        endCircle = isProj0Start ? proj1 : proj0;
    if (isSkewed()) {
      projections.addAll(_projectRoundWithSkew(startCircle, endCircle));
    } else {
      projections.addAll(_projectRoundNoSkew(startCircle, endCircle));
    }
    return projections;
  }

  /// Project stroke width on points returning projections for each point as follows:
  /// - `miter`: 1 point corresponding to the outer boundary. If the miter limit is exceeded, it will be 2 points (becomes bevel)
  /// - `bevel`: 2 points corresponding to the bevel possible boundaries, orthogonal to the stroke.
  /// - `round`: same as `bevel` when it has no skew, with skew are 4 points.
  @override
  List<Point> projectPoints() {
    switch (options.strokeLineJoin) {
      case 'miter':
        return projectMiter();
      case 'round':
        return projectRound();
      default:
        return projectBevel();
    }
  }

  @override
  List<TProjection> project() => projectPoints()
      .map((point) => TProjection(
            originPoint: A,
            projectedPoint: point,
            angle: alpha,
            bisector: bisector,
          ))
      .toList();
}
