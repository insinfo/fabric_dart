// Port of the `transformPath` tests of fabric.js `src/util/path/index.spec.ts`
// (they depend on the `Path` shape).
@TestOn('browser')
library;

import 'package:fabric_dart/src/shapes/path.dart';
import 'package:fabric_dart/src/util/path/index.dart';
import 'package:test/test.dart';

void main() {
  group('transformPath', () {
    test('can scale a path by 2', () {
      final path = Path('M 100 100 L 200 100 L 170 200 z');
      final oldPath = path.path;
      final newPath = transformPath(path.path, [2, 0, 0, 2, 0, 0]);
      expect(joinPath(oldPath), 'M 100 100 L 200 100 L 170 200 Z');
      expect(joinPath(newPath), 'M 200 200 L 400 200 L 340 400 Z');
    });

    test('can apply a generic transform', () {
      final path = Path('M 100 100 L 200 100 L 170 200 z');
      final oldPath = path.path;
      final newPath =
          transformPath(path.path, [1, 2, 3, 4, 5, 6], path.pathOffset);
      expect(joinPath(oldPath), 'M 100 100 L 200 100 L 170 200 Z');
      expect(joinPath(newPath), 'M -195 -294 L -95 -94 L 175 246 Z');
    });
  });
}
