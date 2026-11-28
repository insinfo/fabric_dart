// Port of fabric.js `src/brushes/CircleBrush.test.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/brushes/circle_brush.dart';
import 'package:fabric_dart/src/canvas/canvas.dart';
import 'package:test/test.dart';

void main() {
  group('CircleBrush', () {
    test('can be initialized', () {
      // PORT NOTE: TS passes the id 'test' of a non-existing element; the
      // Dart Canvas creates its own element when given null.
      final canvas = Canvas(null, {});
      final circleBrush = CircleBrush(canvas);
      expect(circleBrush, isA<CircleBrush>());
      expect(circleBrush.points, isEmpty);
      canvas.dispose();
    });
  });
}
