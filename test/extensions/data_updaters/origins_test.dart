// Port of fabric.js `packages/data-updaters/src/origins/index.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/extensions/data_updaters/origins/index.dart';
import 'package:fabric_dart/src/shapes/group.dart';
import 'package:fabric_dart/src/shapes/object/object.dart';
import 'package:fabric_dart/src/shapes/path.dart';
import 'package:fabric_dart/src/shapes/rect.dart';
import 'package:test/test.dart';

import '../../support/matchers.dart' show jsRound;

void main() {
  installOriginWrapperUpdater();

  BaseFabricObject.ownDefaults['originX'] = 'center';
  BaseFabricObject.ownDefaults['originY'] = 'center';

  group('installOriginWrapperUpdater', () {
    test('works with Path', () async {
      final pathObject = <String, dynamic>{
        'type': 'Path',
        'originX': 0.3,
        'originY': 'bottom',
        'left': 101,
        'top': 102,
        'width': 200,
        'height': 200,
        'fill': 'red',
        'stroke': 'blue',
        'strokeWidth': 0,
        'strokeDashArray': null,
        'strokeLineCap': 'butt',
        'strokeDashOffset': 0,
        'strokeLineJoin': 'miter',
        'strokeMiterLimit': 4,
        'scaleX': 1,
        'scaleY': 1,
        'angle': 0,
        'flipX': false,
        'flipY': false,
        'opacity': 1,
        'path': [
          ['M', 100, 100],
          ['L', 300, 100],
          ['L', 200, 300],
          ['Z'],
        ],
        'shadow': null,
        'visible': true,
        'backgroundColor': '',
        'fillRule': 'nonzero',
        'paintFirst': 'fill',
        'globalCompositeOperation': 'source-over',
        'skewX': 0,
        'skewY': 0,
        'strokeUniform': false,
      };
      expect(pathObject['left'], 101);
      expect(pathObject['top'], 102);
      final instance = await Path.fromObject(pathObject);
      expect(instance.left, 141);
      expect(instance.top, 2);
      expect(instance.originX, 'center');
      expect(instance.originY, 'center');
    });
    test('works with Group objects', () async {
      final rect1 = Rect({
        'top': 100,
        'left': 100,
        'width': 30,
        'height': 10,
        'originX': 'center',
        'originY': 0.1,
      });
      final rect2 = Rect({
        'top': 120,
        'left': 50,
        'width': 10,
        'height': 40,
        'strokeWidth': 0,
        'originY': 'center',
        'originX': 0.1,
      });

      final g = Group([
        rect1,
        rect2
      ], {
        'originX': 'left',
        'originY': 'top',
        'top': 100,
        'left': 200,
      });
      final obj = g.toObject();
      final objects = obj['objects'] as List;
      expect((objects[0] as Map)['top'], -19.45);
      expect((objects[0] as Map)['left'], 17.75);
      expect((objects[1] as Map)['top'], 0.55);
      expect((objects[1] as Map)['left'], -32.25);
      expect(obj['top'], 100);
      expect(obj['left'], 200);
      final instance = await Group.fromObject(obj);
      // TS `Math.round`
      expect(jsRound(instance.$objects[0].top), -15);
      expect(instance.$objects[0].left, 17.75);
      expect(instance.$objects[1].top, 0.55);
      expect(instance.$objects[1].left, -28.25);
      expect(instance.top, 120.55);
      expect(instance.left, 233.25);
    });
  });
}
