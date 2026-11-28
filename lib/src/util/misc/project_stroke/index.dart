// Port of fabric.js `src/util/misc/projectStroke/index.ts`.

import '../../../point.dart';
import '../../internals/find_right.dart';
import 'stroke_line_cap_projections.dart';
import 'stroke_line_join_projections.dart';
import 'types.dart';

export 'types.dart';

///
/// Used to calculate object's bounding box
///
/// @see https://github.com/fabricjs/fabric.js/pull/8344
///
List<TProjection> projectStrokeOnPoints(
  List<XY> points,
  TProjectStrokeOnPointsOptions options, [
  bool openPath = false,
]) {
  final projections = <TProjection>[];

  if (points.isEmpty) {
    return projections;
  }

  // first we remove duplicate neighboring points
  final reduced = points.fold<List<Point>>(
    [Point.fromXY(points[0])],
    (reduced, point) {
      if (!reduced[reduced.length - 1].eq(point)) {
        reduced.add(Point.fromXY(point));
      }
      return reduced;
    },
  );

  if (reduced.length == 1) {
    openPath = true;
  } else if (!openPath) {
    // remove points from end in case they equal the first point
    // in order to correctly project the first point
    final start = reduced[0];
    final index = findIndexRight(reduced, (point, _, __) => !point.eq(start));
    reduced.removeRange(index + 1, reduced.length);
  }

  final pts = reduced;
  for (var index = 0; index < pts.length; index++) {
    final A = pts[index];
    XY B, C;
    if (index == 0) {
      C = pts.length > 1 ? pts[1] : A;
      B = openPath ? A : pts[pts.length - 1];
    } else if (index == pts.length - 1) {
      B = pts[index - 1];
      C = openPath ? A : pts[0];
    } else {
      B = pts[index - 1];
      C = pts[index + 1];
    }

    if (openPath && pts.length == 1) {
      projections.addAll(StrokeLineCapProjections(A, A, options).project());
    } else if (openPath && (index == 0 || index == pts.length - 1)) {
      projections.addAll(
        StrokeLineCapProjections(A, index == 0 ? C : B, options).project(),
      );
    } else {
      projections.addAll(
        StrokeLineJoinProjections(A, B, C, options).project(),
      );
    }
  }

  return projections;
}
