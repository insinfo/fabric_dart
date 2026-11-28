// Port of fabric.js `src/util/misc/objectTransforms.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/shapes/rect.dart';
import 'package:fabric_dart/src/util/misc/object_transforms.dart';
import 'package:test/test.dart';

void main() {
  group('objectTransforms', () {
    group('saveObjectTransform', () {
      test('it extracts object transform values', () {
        final rect = Rect({
          'top': 1,
          'width': 100,
          'height': 100,
          'angle': 30,
          'scaleX': 2,
          'scaleY': 1,
          'flipX': true,
          'flipY': true,
          'skewX': 30,
          'skewY': 30,
        });

        final transform = saveObjectTransform(rect);

        expect(transform['skewX'], 30);
        expect(transform['skewY'], 30);
        expect(transform['scaleX'], 2);
        expect(transform['scaleY'], 1);
        expect(transform['flipX'], true);
        expect(transform['flipY'], true);
        expect(transform['angle'], 30);
      });
    });

    group('resetObjectTransform', () {
      test('resets all transformation properties to default values', () {
        final rect = Rect({
          'top': 1,
          'width': 100,
          'height': 100,
          'angle': 30,
          'scaleX': 2,
          'scaleY': 1,
          'flipX': true,
          'flipY': true,
          'skewX': 30,
          'skewY': 30,
        });

        expect(rect.skewX, 30);
        expect(rect.skewY, 30);
        expect(rect.scaleX, 2);
        expect(rect.scaleY, 1);
        expect(rect.flipX, true);
        expect(rect.flipY, true);
        expect(rect.angle, 30);

        resetObjectTransform(rect);

        expect(rect.skewX, 0);
        expect(rect.skewY, 0);
        expect(rect.scaleX, 1);
        expect(rect.scaleY, 1);
        expect(rect.flipX, false);
        expect(rect.flipY, false);
        expect(rect.angle, 0);
      });
    });
  });
}
