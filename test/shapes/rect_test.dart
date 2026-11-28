// Port of fabric.js `src/shapes/Rect.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/constants.dart' show VERSION;
import 'package:fabric_dart/src/gradient/gradient.dart';
import 'package:fabric_dart/src/parser/load_svg_from_string.dart';
import 'package:fabric_dart/src/pattern/pattern.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:fabric_dart/src/shapes/rect.dart';
import 'package:test/test.dart';

import '../support/utils.dart';

final Map<String, dynamic> REFERENCE_RECT =
    createReferenceObject('Rect', {'rx': 0, 'ry': 0});

void main() {
  group('Rect', () {
    test('constructor', () {
      final rect = Rect();
      expect(rect, isA<Rect>());
      expect(rect, isA<FabricObject>(), reason: 'Inherits from FabricObject');
      expect(Rect.classType, 'Rect');
      expect(rect.constructorType, 'Rect');
    });

    test('cache properties', () {
      expect(Rect.cacheProperties, contains('rx'));
      expect(Rect.cacheProperties, contains('ry'));
    });

    test('toObject', () {
      final rect = Rect();
      expect(rect.toObject(), equals(REFERENCE_RECT));
    });

    test('fromObject', () async {
      final rect = await Rect.fromObject(REFERENCE_RECT);
      expect(rect, isA<Rect>());
      expect(rect.toObject(), equals(REFERENCE_RECT));

      Map<String, dynamic> gradient() => {
            'type': 'linear',
            'coords': {'x1': 0, 'y1': 0, 'x2': 200, 'y2': 0},
            'colorStops': [
              {'offset': '0', 'color': 'rgb(255,0,0)', 'opacity': 1},
              {'offset': '1', 'color': 'rgb(0,0,255)', 'opacity': 1},
            ],
            'offsetX': 0,
            'offsetY': 0,
          };
      final expectedObject = {
        ...REFERENCE_RECT,
        'fill': gradient(),
        'stroke': gradient(),
      };
      final rect2 = await Rect.fromObject(expectedObject);
      expect(rect2.fill, isA<Gradient>());
      expect(rect2.stroke, isA<Gradient>());
    });

    test('Rect.fromObject with pattern fill', () async {
      final fillObj = {
        'type': 'Pattern',
        'source':
            'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z/C/HgAGgwJ/lK3Q6wAAAABJRU5ErkJggg==',
      };
      final rect = await Rect.fromObject({'fill': fillObj});
      expect(rect.fill, isA<Pattern>());
    });

    test('Rect.fromElement', () async {
      final elRect = createSVGElement('rect');
      final rect = await Rect.fromElement(elRect);
      expect(rect, isA<Rect>());
      expect(rect.toObject(), equals({...REFERENCE_RECT, 'visible': false}));
    });

    test('fromElement with custom attributes', () async {
      final elRectWithAttrs = createSVGElement('rect', {
        'x': 10,
        'y': 20,
        'width': 222,
        'height': 333,
        'rx': 11,
        'ry': 12,
        'fill': 'rgb(255,255,255)',
        'opacity': 0.45,
        'stroke': 'blue',
        'stroke-width': 3,
        'stroke-dasharray': '5, 2',
        'stroke-linecap': 'round',
        'stroke-linejoin': 'bevel',
        'stroke-miterlimit': 5,
        'vector-effect': 'non-scaling-stroke',
      });
      final rectWithAttrs = await Rect.fromElement(elRectWithAttrs);
      expect(rectWithAttrs, isA<Rect>());
      expect(rectWithAttrs.strokeUniform, isTrue,
          reason: 'strokeUniform is parsed');
      final expectedObject = {
        ...REFERENCE_RECT,
        'left': 10,
        'top': 20,
        'width': 222,
        'height': 333,
        'fill': 'rgb(255,255,255)',
        'opacity': 0.45,
        'stroke': 'blue',
        'strokeWidth': 3,
        'strokeDashArray': [5, 2],
        'strokeLineCap': 'round',
        'strokeLineJoin': 'bevel',
        'strokeMiterLimit': 5,
        'rx': 11,
        'ry': 12,
        'strokeUniform': true,
      };
      expect(rectWithAttrs.toObject(), equals(expectedObject));
    });

    test('clone with rounded corners', () async {
      final rect = Rect({'width': 100, 'height': 100, 'rx': 20, 'ry': 30});
      final clone = await rect.clone();
      expect(clone.get('rx'), rect.get('rx'));
      expect(clone.get('ry'), rect.get('ry'));
    });

    test('toSVG with rounded corners', () {
      final rect = Rect({
        'left': 50,
        'top': 50,
        'width': 100,
        'height': 100,
        'rx': 20,
        'ry': 30,
        'strokeWidth': 0,
      });
      expect(
        rect.toSVG(),
        '<g transform="matrix(1 0 0 1 50 50)"  >\n<rect style="stroke: none; stroke-width: 0; stroke-dasharray: none; stroke-linecap: butt; stroke-dashoffset: 0; stroke-linejoin: miter; stroke-miterlimit: 4; fill: rgb(0,0,0); fill-rule: nonzero; opacity: 1;"  x="-50" y="-50" rx="20" ry="30" width="100" height="100" />\n</g>\n',
      );
    });

    test('toSVG with alpha colors fill', () {
      final rect = Rect({
        'left': 50,
        'top': 50,
        'width': 100,
        'height': 100,
        'strokeWidth': 0,
        'fill': 'rgba(255, 0, 0, 0.5)',
      });
      expect(
        rect.toSVG(),
        '<g transform="matrix(1 0 0 1 50 50)"  >\n<rect style="stroke: none; stroke-width: 0; stroke-dasharray: none; stroke-linecap: butt; stroke-dashoffset: 0; stroke-linejoin: miter; stroke-miterlimit: 4; fill: rgb(255,0,0); fill-opacity: 0.5; fill-rule: nonzero; opacity: 1;"  x="-50" y="-50" rx="0" ry="0" width="100" height="100" />\n</g>\n',
      );
    });

    test('toSVG with id', () {
      final rect = Rect({
        'id': 'myRect',
        'width': 100,
        'height': 100,
        'strokeWidth': 0,
        'fill': 'rgba(255, 0, 0, 0.5)',
      });
      expect(
        rect.toSVG(),
        '<g transform="matrix(1 0 0 1 0 0)" id="myRect"  >\n<rect style="stroke: none; stroke-width: 0; stroke-dasharray: none; stroke-linecap: butt; stroke-dashoffset: 0; stroke-linejoin: miter; stroke-miterlimit: 4; fill: rgb(255,0,0); fill-opacity: 0.5; fill-rule: nonzero; opacity: 1;"  x="-50" y="-50" rx="0" ry="0" width="100" height="100" />\n</g>\n',
      );
    });

    test('toSVG with alpha colors stroke', () {
      final rect = Rect({
        'top': 50,
        'width': 100,
        'height': 100,
        'strokeWidth': 0,
        'fill': '',
        'stroke': 'rgba(255, 0, 0, 0.5)',
      });
      expect(
        rect.toSVG(),
        '<g transform="matrix(1 0 0 1 0 50)"  >\n<rect style="stroke: rgb(255,0,0); stroke-opacity: 0.5; stroke-width: 0; stroke-dasharray: none; stroke-linecap: butt; stroke-dashoffset: 0; stroke-linejoin: miter; stroke-miterlimit: 4; fill: none; fill-rule: nonzero; opacity: 1;"  x="-50" y="-50" rx="0" ry="0" width="100" height="100" />\n</g>\n',
      );
    });

    test('toSVG with paintFirst set to stroke', () {
      final rect = Rect({
        'left': 50,
        'width': 100,
        'height': 100,
        'paintFirst': 'stroke',
      });
      expect(
        rect.toSVG(),
        '<g transform="matrix(1 0 0 1 50 0)"  >\n<rect style="stroke: none; stroke-width: 1; stroke-dasharray: none; stroke-linecap: butt; stroke-dashoffset: 0; stroke-linejoin: miter; stroke-miterlimit: 4; fill: rgb(0,0,0); fill-rule: nonzero; opacity: 1;"  paint-order="stroke"  x="-50" y="-50" rx="0" ry="0" width="100" height="100" />\n</g>\n',
      );
    });

    test('toObject without default values', () {
      final options = <String, dynamic>{
        'width': 69,
        'height': 50,
        'left': 10,
        'top': 20,
        'version': VERSION,
      };
      final rect = Rect(options);
      rect.includeDefaultValues = false;
      expect(rect.toObject(), equals({'type': 'Rect', ...options}));
    });

    test('paintFirst life cycle', () async {
      const svg =
          '<svg><rect x="10" y="10" height="50" width="55" fill="red" stroke="blue" paint-order="stroke" /></svg>';
      final objects = (await loadSVGFromString(svg)).objects;
      final rect = objects[0];
      expect(rect, isNotNull);
      final rectObject = rect!.toObject();
      final rectSvg = rect.toSVG();
      expect(rect.paintFirst, 'stroke');
      expect(rectObject['paintFirst'], 'stroke');
      expect(rectSvg, contains('paint-order="stroke"'));
    });

    // Dart-only (no TS counterpart): kept from the port phase.
    test('rx/ry are mirrored when only one is set', () {
      expect(Rect({'rx': 5}).ry, 5);
      expect(Rect({'ry': 7}).rx, 7);
    });

    group('svg attribute injection', () {
      test('properties are properly escaped', () {
        final rect = Rect({
          'id': 'asd"><script>alert(1)</script>',
          'width': 100,
          'height': 100,
        });
        expect(
          rect.toSVG(),
          contains('id="asd&quot;&gt;&lt;script&gt;alert(1)&lt;/script&gt;"'),
        );
      });
      test('polyglot test', () {
        const polyglotPayload =
            'jaVasCript:/*-/*`/*\\`/*\'/*"/**/(/* */oNcliCk=alert() )';
        final rect = Rect({'id': polyglotPayload, 'width': 100, 'height': 100});
        expect(rect.toSVG(), isNot(contains(polyglotPayload)));
      });
    });
  });
}
