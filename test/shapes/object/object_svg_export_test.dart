// Port of fabric.js `src/shapes/Object/objectSvgExport.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/shadow.dart';
import 'package:fabric_dart/src/shapes/circle.dart';
import 'package:fabric_dart/src/shapes/ellipse.dart';
import 'package:fabric_dart/src/shapes/image.dart';
import 'package:fabric_dart/src/shapes/rect.dart';
import 'package:fabric_dart/src/shapes/text/text.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

const String MALICIOUS = 'x" /><script>alert(1)</script>';
const String MALICIOUS2 =
    'x" onclick="alert(\'svg animatetransform onbegin\')"';
const String ONCLICK_PAYLOAD =
    'onclick="alert(\'svg animatetransform onbegin\')"';

void main() {
  for (final payload in [MALICIOUS, MALICIOUS2]) {
    group('Object SVG export sanitization ($payload)', () {
      test('sanitizes object id attributes', () {
        final rect = Rect({
          'id': payload,
          'width': 10,
          'height': 10,
        });

        final svg = rect.toSVG();
        expect(svg, isNot(contains('<script>')));
        expect(svg, isNot(contains(ONCLICK_PAYLOAD)));
      });

      test('sanitizes object style attributes', () {
        final rect = Rect({
          'width': 10,
          'height': 10,
          'fillRule': payload,
          'strokeLineCap': payload,
          'strokeLineJoin': payload,
          'strokeDashArray': [payload],
          'paintFirst': payload,
          'shadow': Shadow({
            'color': 'rgba(0, 0, 0, 0.5)',
            'blur': 0,
            'offsetX': 0,
            'offsetY': 0,
          }),
        });
        rect.shadow!.id = payload;

        final svg = rect.toSVG();
        expect(svg, isNot(contains('<script>')));
        expect(svg, isNot(contains(ONCLICK_PAYLOAD)));
      });

      test('sanitizes circle radius output', () {
        final circle = Circle({'radius': payload});

        final svg = circle.toSVG();
        expect(svg, isNot(contains('<script>')));
        expect(svg, isNot(contains(ONCLICK_PAYLOAD)));
      });

      test('sanitizes ellipse radii output', () {
        final ellipse = Ellipse({'rx': payload, 'ry': payload});

        final svg = ellipse.toSVG();
        expect(svg, isNot(contains('<script>')));
        expect(svg, isNot(contains(ONCLICK_PAYLOAD)));
      });

      test('sanitizes text content and font attributes', () {
        final text = FabricText('<script>alert(1)</script>', {
          'fontFamily': 'Times New Roman $payload',
        });

        final svg = text.toSVG();
        expect(svg, isNot(contains('<script>')));
        expect(svg, isNot(contains(ONCLICK_PAYLOAD)));
      });

      test('sanitizes text style overrides', () {
        final text = FabricText('x', {
          'styles': {
            0: {
              0: {
                'fill': 'red $payload',
                'fontFamily': 'Times $payload',
                'fontWeight': 'bold $payload',
                'fontStyle': 'italic $payload',
                'fontSize': payload,
              },
            },
          },
        });

        final svg = text.toSVG();
        expect(svg, isNot(contains('<script>')));
        expect(svg, isNot(contains(ONCLICK_PAYLOAD)));
      });

      test('sanitizes image src output', () {
        final element = web.HTMLImageElement()
          ..width = 10
          ..height = 10;
        element.src = 'data:image/svg+xml,<svg>$payload</svg>';
        final image = FabricImage(element, {'width': 10, 'height': 10});

        final svg = image.toSVG();
        expect(svg, isNot(contains('<script>')));
        expect(svg, isNot(contains(ONCLICK_PAYLOAD)));
      });
    });
  }

  group('Object SVG style declaration sanitization', () {
    test('drops unsafe inline style values from object svg styles', () {
      final rect = Rect({
        'width': 10,
        'height': 10,
        'fillRule': 'evenodd; filter:url(javascript:alert(1))',
        'strokeLineCap': 'round; opacity:0',
        'strokeLineJoin': 'bevel; fill:url(#x)',
        'strokeDashArray': ['4', '2; fill:url(#x)'],
        'strokeDashOffset': '1; opacity:0',
        'strokeMiterLimit': '4; opacity:0',
        'opacity': '1; visibility:hidden',
      });

      final svgStyles = rect.getSvgStyles();
      expect(svgStyles, isNot(contains('fill-rule:')));
      expect(svgStyles, isNot(contains('stroke-linecap:')));
      expect(svgStyles, isNot(contains('stroke-linejoin:')));
      expect(svgStyles, isNot(contains('stroke-dasharray:')));
      expect(svgStyles, isNot(contains('stroke-dashoffset:')));
      expect(svgStyles, isNot(contains('stroke-miterlimit:')));
      expect(svgStyles, isNot(contains('opacity:')));
      expect(svgStyles, isNot(contains('javascript:')));
      expect(svgStyles, isNot(contains('filter:url')));
    });
  });
}
