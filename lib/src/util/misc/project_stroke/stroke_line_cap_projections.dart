// Port of fabric.js `src/util/misc/projectStroke/StrokeLineCapProjections.ts`.
// ignore_for_file: non_constant_identifier_names

import '../../../point.dart';
import '../vectors.dart';
import 'stroke_line_join_projections.dart';
import 'stroke_projections_base.dart';
import 'types.dart';

/// class in charge of finding projections for each type of line cap for start/end of an open path
/// @see [Open path projections at #8344](https://github.com/fabricjs/fabric.js/pull/8344#1-open-path)
///
/// Reference:
/// - MDN:
///   - https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/lineCap
///   - https://developer.mozilla.org/en-US/docs/Web/SVG/Attribute/stroke-linecap
/// - Spec: https://html.spec.whatwg.org/multipage/canvas.html#dom-context-2d-linecap-dev
/// - Playground to understand how the line joins works: https://hypertolosana.github.io/efficient-webgl-stroking/index.html
/// - View the calculated projections for each of the control points: https://codesandbox.io/s/project-stroke-points-with-context-to-trace-b8jc4j?file=/src/index.js
class StrokeLineCapProjections extends StrokeProjectionsBase {
  StrokeLineCapProjections(XY A, XY T, TProjectStrokeOnPointsOptions options)
      : A = Point.fromXY(A),
        T = Point.fromXY(T),
        super(options);

  /// edge point
  Point A;

  /// point next to edge point
  Point T;

  @override
  Point calcOrthogonalProjection(Point from, Point to, [double? magnitude]) {
    final vector = createSideVector(from, to);
    return scaleUnitVector(
        getOrthonormalVector(vector), magnitude ?? strokeProjectionMagnitude);
  }

  /// OPEN PATH START/END - Line cap: Butt
  /// Calculation: to find the projections, just find the points orthogonal to the stroke
  ///
  /// @see https://github.com/fabricjs/fabric.js/pull/8344#1-1-butt
  List<Point> projectButt() => [
        projectOrthogonally(A, T, strokeProjectionMagnitude),
        projectOrthogonally(A, T, -strokeProjectionMagnitude),
      ];

  /// OPEN PATH START/END - Line cap: Round
  /// Calculation: same as stroke line join `round`
  ///
  /// @see https://github.com/fabricjs/fabric.js/pull/8344#1-2-round
  List<Point> projectRound() {
    final projections = <Point>[];

    if (!isSkewed() && A.eq(T)) {
      /* 1 point case without `skew`
        When `strokeUniform` is true, scaling has no effect.
        So we divide by scale, to remove its effect.
      */
      final projection = Point(1, 1)
          .scalarMultiply(strokeProjectionMagnitude)
          .multiply(strokeUniformScalar);
      projections.addAll([
        applySkew(A.add(projection)),
        applySkew(A.subtract(projection)),
      ]);
    } else {
      projections.addAll(
        StrokeLineJoinProjections(A, T, T, options).projectRound(),
      );
    }

    return projections;
  }

  /// OPEN PATH START/END - Line cap: Square
  /// Calculation: project a rectangle of points on the stroke in the opposite direction of the vector `AT`
  ///
  /// @see https://github.com/fabricjs/fabric.js/pull/8344#1-3-square
  List<Point> projectSquare() {
    final projections = <Point>[];

    if (A.eq(T)) {
      /* 1 point case without `skew`
        When `strokeUniform` is true, scaling has no effect.
        So we divide by scale, to remove its effect.
      */
      final projection = Point(1, 1)
          .scalarMultiply(strokeProjectionMagnitude)
          .multiply(strokeUniformScalar);
      projections.addAll([A.add(projection), A.subtract(projection)]);
    } else {
      final orthogonalProjection =
          calcOrthogonalProjection(A, T, strokeProjectionMagnitude);
      final strokePointingOut = scaleUnitVector(
        getUnitVector(createSideVector(A, T)),
        -strokeProjectionMagnitude,
      );
      final projectedA = A.add(strokePointingOut);
      projections.addAll([
        projectedA.add(orthogonalProjection),
        projectedA.subtract(orthogonalProjection),
      ]);
    }

    return projections.map((p) => applySkew(p)).toList();
  }

  @override
  List<Point> projectPoints() {
    switch (options.strokeLineCap) {
      case 'round':
        return projectRound();
      case 'square':
        return projectSquare();
      default:
        return projectButt();
    }
  }

  @override
  List<TProjection> project() => projectPoints()
      .map((point) => TProjection(originPoint: A, projectedPoint: point))
      .toList();
}
