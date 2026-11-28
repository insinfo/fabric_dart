// Dart-only test (`projectStroke/index.ts` has no TS spec). Moved from the
// former aggregated `test/util/misc/misc_test.dart`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/util/misc/bounding_box_from_points.dart';
import 'package:fabric_dart/src/util/misc/project_stroke/index.dart';
import 'package:test/test.dart';

TProjectStrokeOnPointsOptions _options() => TProjectStrokeOnPointsOptions(
      strokeWidth: 2,
      strokeLineCap: 'butt',
      strokeLineJoin: 'miter',
      strokeMiterLimit: 4,
      strokeUniform: false,
      scaleX: 1,
      scaleY: 1,
      skewX: 0,
      skewY: 0,
    );

void main() {
  group('projectStrokeOnPoints (port extra)', () {
    test('projects a simple open path', () {
      final projections =
          projectStrokeOnPoints([Point(0, 0), Point(10, 0)], _options(), true);
      expect(projections.length, 4);
      final ys = projections.map((p) => p.projectedPoint.y.abs()).toSet();
      expect(ys, {1});
    });
    test('projects a closed path with miter', () {
      final projections = projectStrokeOnPoints(
        [Point(0, 0), Point(10, 0), Point(10, 10), Point(0, 10)],
        _options(),
      );
      final bbox = makeBoundingBoxFromPoints(
          projections.map((p) => p.projectedPoint).toList());
      expect(bbox.left, closeTo(-1, 1e-9));
      expect(bbox.top, closeTo(-1, 1e-9));
      expect(bbox.width, closeTo(12, 1e-9));
      expect(bbox.height, closeTo(12, 1e-9));
    });
  });
}
