// Port of fabric.js `src/shapes/Object/Object-clip-path.spec.ts`.
@TestOn('browser')
library;

import 'dart:js_interop';

import 'package:fabric_dart/src/canvas/canvas.dart';
import 'package:fabric_dart/src/color/color.dart';
import 'package:fabric_dart/src/constants.dart' show VERSION;
import 'package:fabric_dart/src/shapes/circle.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:fabric_dart/src/shapes/rect.dart';
import 'package:fabric_dart/src/shapes/text/text.dart';
import 'package:test/test.dart';

void main() {
  group('Object - clipPath', () {
    test('constructor & properties', () {
      final cObj = FabricObject();

      expect(cObj.clipPath, isNull,
          reason: 'clipPath should not be defined out of the box');
    });

    test('toObject with clipPath', () {
      final emptyObjectRepr = <String, dynamic>{
        'version': VERSION,
        'type': 'FabricObject',
        'originX': 'center',
        'originY': 'center',
        'left': 0,
        'top': 0,
        'width': 0,
        'height': 0,
        'fill': 'rgb(0,0,0)',
        'stroke': null,
        'strokeWidth': 1,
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

      final cObj = FabricObject();

      expect(cObj.toObject(), equals(emptyObjectRepr),
          reason: 'initial object representation');

      cObj.clipPath = FabricObject();

      expect(
          cObj.toObject(),
          equals({
            ...emptyObjectRepr,
            'clipPath': {
              ...emptyObjectRepr,
              'inverted': cObj.clipPath!.inverted,
              'absolutePositioned': cObj.clipPath!.absolutePositioned,
            },
          }),
          reason: 'object with clipPath representation');

      cObj.clipPath!.excludeFromExport = true;

      expect(cObj.toObject()['clipPath'], isNull,
          reason:
              'clipPath should be undefined when excludeFromExport is true');
    });

    test('from object with clipPath', () async {
      final rect = Rect({'width': 100, 'height': 100});

      rect.clipPath = Circle({'radius': 50});

      final toObject = rect.toObject();
      final newRect = await Rect.fromObject(toObject);

      expect(newRect.clipPath, isA<Circle>(), reason: 'clipPath is enlived');
      expect(newRect.clipPath!.get('radius'), 50,
          reason: 'radius is restored correctly');
    });

    test('from object with clipPath inverted, absolutePositioned', () async {
      final rect = Rect({'width': 100, 'height': 100});

      rect.clipPath = Circle({
        'radius': 50,
        'inverted': true,
        'absolutePositioned': true,
      });

      final toObject = rect.toObject();
      final newRect = await Rect.fromObject(toObject);

      expect(newRect.clipPath, isA<Circle>(), reason: 'clipPath is enlived');
      expect(newRect.clipPath!.get('radius'), 50,
          reason: 'radius is restored correctly');
      expect(newRect.clipPath!.inverted, isTrue,
          reason: 'inverted is restored correctly');
      expect(newRect.clipPath!.absolutePositioned, isTrue,
          reason: 'absolutePositioned is restored correctly');
    });

    test('from object with clipPath, nested', () async {
      final rect = Rect({'width': 100, 'height': 100});

      rect.clipPath = Circle({'radius': 50});
      rect.clipPath!.clipPath = FabricText('clipPath');

      final toObject = rect.toObject();
      final newRect = await Rect.fromObject(toObject);

      expect(newRect.clipPath, isA<Circle>(), reason: 'clipPath is enlived');
      expect(newRect.clipPath!.get('radius'), 50,
          reason: 'radius is restored correctly');
      expect(newRect.clipPath!.clipPath, isA<FabricText>(),
          reason: 'nested clipPath is enlived');
      expect(newRect.clipPath!.clipPath!.get('text'), 'clipPath',
          reason: 'instance is restored correctly');
    });

    test('from object with clipPath, nested inverted, absolutePositioned',
        () async {
      final rect = Rect({'width': 100, 'height': 100});

      rect.clipPath = Circle({'radius': 50});
      rect.clipPath!.clipPath = FabricText('clipPath', {
        'inverted': true,
        'absolutePositioned': true,
      });

      final toObject = rect.toObject();
      final newRect = await Rect.fromObject(toObject);

      expect(newRect.clipPath, isA<Circle>(), reason: 'clipPath is enlived');
      expect(newRect.clipPath!.get('radius'), 50,
          reason: 'radius is restored correctly');
      expect(newRect.clipPath!.clipPath, isA<FabricText>(),
          reason: 'nested clipPath is enlived');
      expect(newRect.clipPath!.clipPath!.get('text'), 'clipPath',
          reason: 'instance is restored correctly');
      expect(newRect.clipPath!.clipPath!.inverted, isTrue,
          reason: 'instance inverted is restored correctly');
      expect(newRect.clipPath!.clipPath!.absolutePositioned, isTrue,
          reason: 'instance absolutePositioned is restored correctly');
    });

    test('_setClippingProperties fix the context props', () {
      final canvas = Canvas();
      final rect = Rect({'width': 100, 'height': 100});
      final ctx = canvas.contextContainer!;

      ctx.fillStyle = 'red'.toJS;
      ctx.strokeStyle = 'blue'.toJS;
      ctx.globalAlpha = 0.3;

      rect.$setClippingProperties(ctx);

      expect((ctx.fillStyle as JSString).toDart, '#000000',
          reason: 'fillStyle is reset');
      expect(Color((ctx.strokeStyle as JSString).toDart).getAlpha(), 0,
          reason: 'stroke style is reset');
      expect(ctx.globalAlpha, 1, reason: 'globalAlpha is reset');
    });
  });
}
