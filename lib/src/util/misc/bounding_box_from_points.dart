// Port of fabric.js `src/util/misc/boundingBoxFromPoints.ts`.

import '../../point.dart';
import '../../typedefs.dart';

/// Calculates bounding box (left, top, width, height) from given `points`
/// @param {XY[]} points
/// @return {Object} Object with left, top, width, height properties
TBBox makeBoundingBoxFromPoints(List<XY> points) {
  double left = 0, top = 0, width = 0, height = 0;

  for (var i = 0, len = points.length; i < len; i++) {
    final x = points[i].x, y = points[i].y;
    if (x > width || i == 0) width = x;
    if (x < left || i == 0) left = x;
    if (y > height || i == 0) height = y;
    if (y < top || i == 0) top = y;
  }

  return TBBox(
    left: left,
    top: top,
    width: width - left,
    height: height - top,
  );
}
