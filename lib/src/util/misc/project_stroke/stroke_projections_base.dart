// Port of fabric.js `src/util/misc/projectStroke/StrokeProjectionsBase.ts`.

import 'dart:math' as math;

import '../../../point.dart';
import '../radians_degrees_conversion.dart';
import '../vectors.dart';
import 'types.dart';

/// @see https://github.com/fabricjs/fabric.js/pull/8344
/// @todo consider removing skewing from points before calculating stroke projection,
/// see https://github.com/fabricjs/fabric.js/commit/494a10ee2f8c2278ae9a55b20bf50cf6ee25b064#commitcomment-94751537
abstract class StrokeProjectionsBase {
  StrokeProjectionsBase(this.options) {
    strokeProjectionMagnitude = options.strokeWidth / 2;
    scale = Point(options.scaleX, options.scaleY);
    strokeUniformScalar = options.strokeUniform
        ? Point(1 / options.scaleX, 1 / options.scaleY)
        : Point(1, 1);
  }

  TProjectStrokeOnPointsOptions options;
  late Point scale;
  late Point strokeUniformScalar;
  late double strokeProjectionMagnitude;

  /// When the stroke is uniform, scaling affects the arrangement of points. So we must take it into account.
  Point createSideVector(XY from, XY to) {
    final v = createVector(from, to);
    return options.strokeUniform ? v.multiply(scale) : v;
  }

  Point calcOrthogonalProjection(Point from, Point to, [double? magnitude]);

  Point projectOrthogonally(Point from, Point to, [double? magnitude]) =>
      applySkew(from.add(calcOrthogonalProjection(from, to, magnitude)));

  bool isSkewed() => options.skewX != 0 || options.skewY != 0;

  Point applySkew(Point point) {
    final p = Point.fromXY(point);
    // skewY must be applied before skewX as this distortion affects skewX calculation
    p.y += p.x * math.tan(degreesToRadians(options.skewY));
    p.x += p.y * math.tan(degreesToRadians(options.skewX));
    return p;
  }

  Point scaleUnitVector(Point unitVector, double scalar) =>
      unitVector.multiply(strokeUniformScalar).scalarMultiply(scalar);

  List<Point> projectPoints();

  List<TProjection> project();
}
