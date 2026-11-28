// Port of fabric.js `src/shapes/Ellipse.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/constants.dart' show VERSION;
import 'package:fabric_dart/src/shapes/ellipse.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:test/test.dart';

import '../support/matchers.dart';
import 'shape_test_utils.dart';

final Map<String, dynamic> REFERENCE_ELLIPSE =
    createReferenceObject('Ellipse', {'rx': 0, 'ry': 0});

void main() {
  group('Ellipse', () {
    test('initializes constructor correctly', () {
      final ellipse = Ellipse();
      expect(ellipse, isA<Ellipse>());
      expect(ellipse, isA<FabricObject>());
      expect(ellipse.constructorType, 'Ellipse');
    });

    test('calculates complexity correctly', () {
      expect(Ellipse().complexity(), 1);
    });

    test('converts to object with correct properties', () {
      final ellipse = Ellipse();
      expect(ellipse.toObject(), equals(REFERENCE_ELLIPSE));

      ellipse.set('left', 100);
      ellipse.set('top', 200);
      ellipse.set('rx', 15);
      ellipse.set('ry', 25);

      expect(
        ellipse.toObject(),
        equals({
          ...REFERENCE_ELLIPSE,
          'left': 100,
          'top': 200,
          'rx': 15,
          'ry': 25,
          'width': 30,
          'height': 50,
        }),
      );

      ellipse.set('rx', 30);
      expect(ellipse.width, ellipse.rx * 2);

      ellipse.set('scaleX', 2);
      expect(ellipse.getRx(), ellipse.rx * ellipse.scaleX);
    });

    test('generates object without defaults', () {
      final circle = Ellipse({'includeDefaultValues': false});
      expect(
        circle.toObject(),
        equals({'type': 'Ellipse', 'version': VERSION, 'left': 0, 'top': 0}),
      );
    });

    test('determines visibility correctly', () {
      final ellipse = Ellipse();
      ellipse.set('rx', 0);
      ellipse.set('ry', 0);
      expect(ellipse.isNotVisible(), isFalse);
      ellipse.set('strokeWidth', 0);
      expect(ellipse.isNotVisible(), isTrue);
    });

    test('generates SVG correctly', () {
      final ellipse = Ellipse({
        'left': 100.5,
        'top': 12.5,
        'rx': 100,
        'ry': 12,
        'fill': 'red',
        'stroke': 'blue',
      });
      expect(
        sanitizeSVG(ellipse.toSVG()),
        '<g transform="matrix(1 0 0 1 100.5 12.5)"  >\n<ellipse style="stroke: rgb(0,0,255); stroke-width: 1; stroke-dasharray: none; stroke-linecap: butt; stroke-dashoffset: 0; stroke-linejoin: miter; stroke-miterlimit: 4; fill: rgb(255,0,0); fill-rule: nonzero; opacity: 1;"  cx="0" cy="0" rx="100" ry="12" />\n</g>\n',
      );
      expect(
        sanitizeSVG(ellipse.toClipPathSVG()),
        '\t<ellipse transform="matrix(1 0 0 1 100.5 12.5)" cx="0" cy="0" rx="100" ry="12" />\n',
      );
    });

    test('generates SVG with clipPath correctly', () {
      final ellipse = Ellipse({
        'left': 100.5,
        'top': 12.5,
        'rx': 100,
        'ry': 12,
        'fill': 'red',
        'stroke': 'blue',
      });
      ellipse.clipPath =
          Ellipse({'rx': 12, 'ry': 100, 'left': 72.5, 'top': 50.5});
      expect(
        sanitizeSVG(ellipse.toSVG()),
        '<g transform="matrix(1 0 0 1 100.5 12.5)" clip-path="url(#SVGID)"  >\n'
        '<clipPath id="SVGID" >\n'
        '\t<ellipse transform="matrix(1 0 0 1 72.5 50.5)" cx="0" cy="0" rx="12" ry="100" />\n'
        '</clipPath>\n'
        '<ellipse style="stroke: rgb(0,0,255); stroke-width: 1; stroke-dasharray: none; stroke-linecap: butt; stroke-dashoffset: 0; stroke-linejoin: miter; stroke-miterlimit: 4; fill: rgb(255,0,0); fill-rule: nonzero; opacity: 1;"  cx="0" cy="0" rx="100" ry="12" />\n'
        '</g>\n',
      );
    });

    test('generates SVG with absolute positioned clipPath correctly', () {
      final ellipse = Ellipse({
        'left': 100.5,
        'top': 12.5,
        'rx': 100,
        'ry': 12,
        'fill': 'red',
        'stroke': 'blue',
      });
      ellipse.clipPath =
          Ellipse({'rx': 12, 'ry': 100, 'left': 72.5, 'top': 50.5});
      ellipse.clipPath!.absolutePositioned = true;
      expect(
        sanitizeSVG(ellipse.toSVG()),
        '<g clip-path="url(#SVGID)"  >\n'
        '<g transform="matrix(1 0 0 1 100.5 12.5)"  >\n'
        '<clipPath id="SVGID" >\n'
        '\t<ellipse transform="matrix(1 0 0 1 72.5 50.5)" cx="0" cy="0" rx="12" ry="100" />\n'
        '</clipPath>\n'
        '<ellipse style="stroke: rgb(0,0,255); stroke-width: 1; stroke-dasharray: none; stroke-linecap: butt; stroke-dashoffset: 0; stroke-linejoin: miter; stroke-miterlimit: 4; fill: rgb(255,0,0); fill-rule: nonzero; opacity: 1;"  cx="0" cy="0" rx="100" ry="12" />\n'
        '</g>\n'
        '</g>\n',
      );
    });

    test('creates from SVG element correctly', () async {
      final elEllipse = createSVGElement('ellipse', {
        'rx': 5,
        'ry': 7,
        'cx': 12,
        'cy': 15,
        'fill': 'ff5555',
        'opacity': 0.5,
        'stroke-width': 2,
        'stroke-dasharray': '5, 2',
        'stroke-linecap': 'round',
        'stroke-linejoin': 'bevel',
        'stroke-miterlimit': 5,
      });
      final oEllipse = await Ellipse.fromElement(elEllipse, {});
      expect(oEllipse, isA<Ellipse>());
      expect(oEllipse.get('rx'), 5);
      expect(oEllipse.get('ry'), 7);
      expect(oEllipse.get('left'), 7);
      expect(oEllipse.get('top'), 8);
      expect(oEllipse.get('fill'), 'ff5555');
      expect(oEllipse.get('opacity'), 0.5);
      expect(oEllipse.get('strokeWidth'), 2);
      expect(oEllipse.get('strokeDashArray'), equals([5, 2]));
      expect(oEllipse.get('strokeLineCap'), 'round');
      expect(oEllipse.get('strokeLineJoin'), 'bevel');
      expect(oEllipse.get('strokeMiterLimit'), 5);
    });

    test('creates from object correctly', () async {
      const left = 112, top = 234, rx = 13.45, ry = 14.78, fill = 'ff5555';
      final ellipse = await Ellipse.fromObject({
        'left': left,
        'top': top,
        'rx': rx,
        'ry': ry,
        'fill': fill,
      });
      expect(ellipse, isA<Ellipse>());
      expect(ellipse.get('left'), left);
      expect(ellipse.get('top'), top);
      expect(ellipse.get('rx'), rx);
      expect(ellipse.get('ry'), ry);
      expect(ellipse.get('fill'), fill);

      final expected = ellipse.toObject();
      final actual = await Ellipse.fromObject(expected);
      expect(actual.toObject(), equals(expected));
    });
  });
}
