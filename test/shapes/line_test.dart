// Port of fabric.js `src/shapes/Line.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/shapes/line.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:fabric_dart/src/util/internals/js_compat.dart' show jsRound;
import 'package:test/test.dart';

import '../support/utils.dart';

void main() {
  group('Line', () {
    final LINE_OBJECT = createReferenceObject('Line', {
      'left': 12,
      'top': 13,
      'width': 2,
      'height': 2,
      'x1': -1,
      'y1': -1,
      'x2': 1,
      'y2': 1,
    });

    test('initializes constructor correctly', () {
      final line = Line([10, 11, 20, 21]);
      expect(line, isA<Line>());
      expect(line, isA<FabricObject>());
      expect(line.constructorType, 'Line');
      expect(line.get('x1'), 10);
      expect(line.get('y1'), 11);
      expect(line.get('x2'), 20);
      expect(line.get('y2'), 21);

      final lineWithoutPoints = Line();
      expect(lineWithoutPoints.get('x1'), 0);
      expect(lineWithoutPoints.get('y1'), 0);
      expect(lineWithoutPoints.get('x2'), 0);
      expect(lineWithoutPoints.get('y2'), 0);
    });

    test('has complexity function', () {
      final line = Line();
      expect(line.complexity, isA<Function>());
    });

    test('generates SVG correctly', () {
      final line = Line([11, 12, 13, 14]);
      expect(
        line.toSVG(),
        '<g transform="matrix(1 0 0 1 12 13)"  >\n<line style="stroke: none; stroke-width: 1; stroke-dasharray: none; stroke-linecap: butt; stroke-dashoffset: 0; stroke-linejoin: miter; stroke-miterlimit: 4; fill: rgb(0,0,0); fill-rule: nonzero; opacity: 1;"  x1="-1" y1="-1" x2="1" y2="1" />\n</g>\n',
      );
    });

    test('converts to object correctly', () {
      final line = Line([11, 12, 13, 14]);
      expect(line.toObject(), equals(LINE_OBJECT));
    });

    test('creates from object correctly', () async {
      final line = await Line.fromObject(LINE_OBJECT);
      expect(line, isA<Line>());
      expect(line.toObject(), equals(LINE_OBJECT));
    });

    test('creates from SVG element correctly', () async {
      final lineEl = createSVGElement('line', {
        'x1': 11,
        'x2': 34,
        'y1': 23,
        'y2': 7,
        'stroke': 'ff5555',
        'stroke-width': 2,
        'stroke-dasharray': '5, 2',
        'stroke-linecap': 'round',
        'stroke-linejoin': 'bevel',
        'stroke-miterlimit': 5,
      });

      final oLine = await Line.fromElement(lineEl);
      expect(oLine, isA<Line>());
      expect(oLine.get('x1'), 11);
      expect(oLine.get('y1'), 23);
      expect(oLine.get('x2'), 34);
      expect(oLine.get('y2'), 7);
      expect(oLine.get('stroke'), 'ff5555');
      expect(oLine.get('strokeWidth'), 2);
      expect(oLine.get('strokeDashArray'), equals([5, 2]));
      expect(oLine.get('strokeLineCap'), 'round');
      expect(oLine.get('strokeLineJoin'), 'bevel');
      expect(oLine.get('strokeMiterLimit'), 5);

      final oLine2 = await Line.fromElement(
          createSVGElement('line', {'x1': 10, 'y1': 20}));
      expect(oLine2.get('x2'), 0);
      expect(oLine2.get('y2'), 0);
    });

    test('allows straight lines to have 0 width or height', () {
      final line1 = Line([10, 10, 100, 10]);
      final line2 = Line([10, 10, 10, 100]);
      expect(line1.get('height'), 0);
      expect(line2.get('width'), 0);
    });

    test('updates width/height when changing x/y coordinates', () {
      final line = Line([50, 50, 100, 100]);
      expect(line.width, 50);
      line.set({'x1': 75, 'y1': 75, 'x2': 175, 'y2': 175});
      expect(line.width, 100);
      expect(line.height, 100);
    });

    test('parses stroke width from style attribute', () async {
      final lineEl = createSVGElement('line');
      lineEl.setAttribute('style', 'stroke-width:4');
      final oLine = await Line.fromElement(lineEl);
      expect(oLine.strokeWidth, 4);
    });

    group('line positioning', () {
      for (final originX in ['left', 'center', 'right']) {
        for (final originY in ['top', 'center', 'bottom']) {
          for (final strokeWidth in [0, 7]) {
            for (final angle in [0, 33, 90]) {
              for (final strokeLineCap in ['butt', 'round', 'square']) {
                test(
                    'positions on center regardless of strokeWidth or origin '
                    '($originX/$originY stroke:$strokeWidth angle:$angle cap:$strokeLineCap)',
                    () {
                  final line = Line([
                    1,
                    1,
                    15,
                    7
                  ], {
                    'strokeWidth': strokeWidth,
                    'originX': originX,
                    'originY': originY,
                    'angle': angle,
                    'strokeLineCap': strokeLineCap,
                  });
                  final center = line.getCenterPoint();
                  expect(jsRound(center.x), 8);
                  expect(jsRound(center.y), 4);
                });
              }
            }
          }
        }
      }
    });
  });
}
