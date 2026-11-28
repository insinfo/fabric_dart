// Port of fabric.js `src/util/misc/boundingBoxFromPoints.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/util/misc/bounding_box_from_points.dart';
import 'package:test/test.dart';

void main() {
  group('boundingBoxFromPoints', () {
    test('creates correct bounding box from array of points', () {
      expect(
        makeBoundingBoxFromPoints([
          Point(50, 50),
          Point(-50, 50),
          Point(50, -50),
          Point(-50, -50),
          Point(50, 50),
          Point(80, -30),
          Point(100, 50),
        ]).toMap(),
        {'left': -50, 'top': -50, 'width': 150, 'height': 100},
        reason: 'bbox should match',
      );
    });
  });
}
