// Port of fabric.js `src/shapes/Circle.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/constants.dart' show VERSION;
import 'package:fabric_dart/src/shapes/circle.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:test/test.dart';

import '../support/utils.dart';

final Map<String, dynamic> REFERENCE_CIRCLE = createReferenceObject('Circle', {
  'radius': 0,
  'startAngle': 0,
  'endAngle': 360,
  'counterClockwise': false,
});

void main() {
  group('Circle', () {
    test('constructor', () {
      final circle = Circle();
      expect(circle, isA<Circle>());
      expect(circle, isA<FabricObject>());
      expect(circle.constructorType, 'Circle');
    });

    test('constructor with radius', () {
      final circle = Circle({'radius': 20});
      expect(circle.width, 40, reason: 'width is set');
      expect(circle.height, 40, reason: 'height is set');
    });

    test('getRadiusX, getRadiusY', () {
      final circle = Circle({'radius': 10});
      expect(circle.getRadiusX(), 10);
      expect(circle.getRadiusY(), 10);

      circle.scale(2);
      expect(circle.getRadiusX(), 20);
      expect(circle.getRadiusY(), 20);

      circle.set('scaleX', 3);
      expect(circle.getRadiusX(), 30);
      expect(circle.getRadiusY(), 20);

      circle.set('scaleY', 4);
      expect(circle.getRadiusX(), 30);
      expect(circle.getRadiusY(), 40);
    });

    test('setRadius', () {
      final circle = Circle({'radius': 10, 'strokeWidth': 0});
      expect(circle.getRadiusX(), 10);
      expect(circle.getRadiusY(), 10);
      expect(circle.width, 20);
      expect(circle.height, 20);

      circle.setRadius(20);
      expect(circle.getRadiusX(), 20);
      expect(circle.getRadiusY(), 20);
      expect(circle.width, 40);
      expect(circle.height, 40);
    });

    test('set radius', () {
      final circle = Circle({'strokeWidth': 0});
      circle.set('radius', 20);
      expect(circle.getRadiusX(), 20);
      expect(circle.getRadiusY(), 20);
      expect(circle.width, 40);
      expect(circle.height, 40);
    });

    test('complexity', () {
      expect(Circle().complexity(), 1);
    });

    test('toObject', () {
      final circle = Circle();
      expect(circle.toObject(), equals(REFERENCE_CIRCLE));

      circle.set('left', 100);
      circle.set('top', 200);
      circle.set('radius', 15);

      expect(
        circle.toObject(),
        equals({
          ...REFERENCE_CIRCLE,
          'left': 100,
          'top': 200,
          'width': 30,
          'height': 30,
          'radius': 15,
        }),
      );
    });

    test('toObject without defaults', () {
      final circle = Circle({'includeDefaultValues': false});
      expect(
        circle.toObject(),
        equals({'type': 'Circle', 'version': VERSION, 'left': 0, 'top': 0}),
      );
    });

    test('toSVG with full circle', () {
      final circle = Circle({
        'width': 100,
        'height': 100,
        'radius': 10,
        'left': 10.5,
        'top': 10.5,
      });
      expect(
        circle.toSVG(),
        '<g transform="matrix(1 0 0 1 10.5 10.5)"  >\n<circle style="stroke: none; stroke-width: 1; stroke-dasharray: none; stroke-linecap: butt; stroke-dashoffset: 0; stroke-linejoin: miter; stroke-miterlimit: 4; fill: rgb(0,0,0); fill-rule: nonzero; opacity: 1;"  cx="0" cy="0" r="10" />\n</g>\n',
      );
      expect(
        circle.toClipPathSVG(),
        '\t<circle transform="matrix(1 0 0 1 10.5 10.5)" cx="0" cy="0" r="10" />\n',
      );
    });

    test('toSVG with half circle', () {
      final circle = Circle({
        'width': 100,
        'height': 100,
        'radius': 10,
        'left': 10.5,
        'top': 10.5,
        'endAngle': 180,
      });
      expect(
        circle.toSVG(),
        '<g transform="matrix(1 0 0 1 10.5 10.5)"  >\n<path d="M 10 0 A 10 10 0 0 1 -10 0" style="stroke: none; stroke-width: 1; stroke-dasharray: none; stroke-linecap: butt; stroke-dashoffset: 0; stroke-linejoin: miter; stroke-miterlimit: 4; fill: rgb(0,0,0); fill-rule: nonzero; opacity: 1;"   />\n</g>\n',
      );
      expect(
        circle.toClipPathSVG(),
        '\t<path d="M 10 0 A 10 10 0 0 1 -10 0" transform="matrix(1 0 0 1 10.5 10.5)"  />\n',
      );
    });

    test('toSVG with counterclockwise half circle', () {
      final circle = Circle({
        'width': 100,
        'height': 100,
        'radius': 10,
        'left': 10.5,
        'top': 10.5,
        'endAngle': 180,
        'counterClockwise': true,
      });
      expect(
        circle.toSVG(),
        '<g transform="matrix(1 0 0 1 10.5 10.5)"  >\n<path d="M 10 0 A 10 10 0 0 0 -10 0" style="stroke: none; stroke-width: 1; stroke-dasharray: none; stroke-linecap: butt; stroke-dashoffset: 0; stroke-linejoin: miter; stroke-miterlimit: 4; fill: rgb(0,0,0); fill-rule: nonzero; opacity: 1;"   />\n</g>\n',
      );
      expect(
        circle.toClipPathSVG(),
        '\t<path d="M 10 0 A 10 10 0 0 0 -10 0" transform="matrix(1 0 0 1 10.5 10.5)"  />\n',
      );
    });

    test('fromElement', () async {
      final elCircle = createSVGElement('circle', {
        'r': 10,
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

      final oCircle = await Circle.fromElement(elCircle, {});
      expect(oCircle, isA<Circle>());
      expect(oCircle.get('radius'), 10);
      expect(oCircle.get('left'), 2);
      expect(oCircle.get('top'), 5);
      expect(oCircle.get('fill'), 'ff5555');
      expect(oCircle.get('opacity'), 0.5);
      expect(oCircle.get('strokeWidth'), 2);
      expect(oCircle.get('strokeDashArray'), equals([5, 2]));
      expect(oCircle.get('strokeLineCap'), 'round');
      expect(oCircle.get('strokeLineJoin'), 'bevel');
      expect(oCircle.get('strokeMiterLimit'), 5);

      final faulty =
          await Circle.fromElement(createSVGElement('circle', {'r': -10}), {});
      expect(faulty.radius, -10, reason: 'radius will default to -10');

      final empty = await Circle.fromElement(createSVGElement('circle'), {});
      expect(empty.radius, 0, reason: 'radius will default to 0');
    });

    test('fromObject', () async {
      const left = 112, top = 234, radius = 13.45, fill = 'ff5555';
      final circle = await Circle.fromObject({
        'left': left,
        'top': top,
        'radius': radius,
        'fill': fill,
      });
      expect(circle, isA<Circle>());
      expect(circle.get('left'), left);
      expect(circle.get('top'), top);
      expect(circle.get('radius'), radius);
      expect(circle.get('fill'), fill);

      final expected = circle.toObject();
      final actual = await Circle.fromObject(expected);
      expect(actual.toObject(), equals(expected));
    });

    test('cloning and radius, width, height', () async {
      final circle = Circle({'radius': 10, 'strokeWidth': 0});
      circle.scale(2);

      final clone = await circle.clone() as Circle;
      expect(clone.width, 20);
      expect(clone.getScaledWidth(), 40);
      expect(clone.height, 20);
      expect(clone.getScaledHeight(), 40);
      expect(clone.radius, 10);
    });
  });
}
