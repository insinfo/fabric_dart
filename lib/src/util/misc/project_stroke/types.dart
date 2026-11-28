// Port of fabric.js `src/util/misc/projectStroke/types.ts`.

import '../../../point.dart';
import '../../../typedefs.dart';

/// TS: `TProjectStrokeOnPointsOptions`
class TProjectStrokeOnPointsOptions {
  TProjectStrokeOnPointsOptions({
    required this.strokeWidth,
    required this.strokeLineCap,
    required this.strokeLineJoin,
    required this.strokeMiterLimit,
    required this.strokeUniform,
    required this.scaleX,
    required this.scaleY,
    required this.skewX,
    required this.skewY,
  });

  double strokeWidth;

  /// `CanvasLineCap`: `'butt' | 'round' | 'square'`
  String strokeLineCap;

  /// `CanvasLineJoin`: `'bevel' | 'miter' | 'round'`
  String strokeLineJoin;

  /// https://developer.mozilla.org/en-US/docs/Web/SVG/Attribute/stroke-miterlimit
  double strokeMiterLimit;
  bool strokeUniform;
  double scaleX;
  double scaleY;
  TDegree skewX;
  TDegree skewY;
}

/// TS: `TProjection`
class TProjection {
  TProjection({
    required this.projectedPoint,
    required this.originPoint,
    this.angle,
    this.bisector,
  });

  Point projectedPoint;
  Point originPoint;
  TRadian? angle;
  Point? bisector;
}
