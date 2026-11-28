// Port of fabric.js `src/shapes/Polygon.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:fabric_dart/src/shapes/polygon.dart';
import 'package:fabric_dart/src/shapes/polyline.dart';
import 'package:fabric_dart/src/util/internals/js_compat.dart' show jsRound;
import 'package:test/test.dart';

import 'shape_test_utils.dart';

List<XY> getPoints() => [Point(10, 12), Point(20, 22)];

List<Map<String, dynamic>> pointMaps(List<XY> points) =>
    points.map((p) => <String, dynamic>{'x': p.x, 'y': p.y}).toList();

final Map<String, dynamic> REFERENCE_OBJECT = createReferenceObject('Polygon', {
  'left': 15,
  'top': 17,
  'width': 10,
  'height': 10,
  'points': pointMaps(getPoints()),
});

const Map<String, dynamic> REFERENCE_EMPTY_OBJECT = {
  'points': [],
  'width': 0,
  'height': 0,
  'top': 0,
  'left': 0,
};

Matcher pointClose(num x, num y, [num delta = 1e-9]) => predicate<Point>(
    (p) => (p.x - x).abs() <= delta && (p.y - y).abs() <= delta,
    'Point($x, $y)');

void main() {
  group('Polygon', () {
    test('constructor', () {
      final polygon = Polygon(getPoints());
      expect(polygon, isA<Polygon>());
      expect(polygon, isA<Polyline>());
      expect(polygon, isA<FabricObject>());
      expect(polygon.constructorType, 'Polygon');
      expect(
        pointMaps(polygon.get('points') as List<XY>),
        equals([
          {'x': 10, 'y': 12},
          {'x': 20, 'y': 22},
        ]),
      );
    });

    test('constructor, with strokeWidth top-left and origins top-left', () {
      final polygon = Polygon(getPoints(),
          {'strokeWidth': 2, 'originX': 'left', 'originY': 'top'});
      expect(polygon.left, 9);
      expect(polygon.top, 11);
    });

    test('constructor, with strokeWidth top-left and origins center-center',
        () {
      final polygon = Polygon(getPoints(),
          {'strokeWidth': 2, 'originX': 'center', 'originY': 'center'});
      expect(polygon.left, 15);
      expect(polygon.top, 17);
    });

    test('constructor, with strokeWidth top-left and origins bottom-right', () {
      final polygon = Polygon(getPoints(),
          {'strokeWidth': 2, 'originX': 'right', 'originY': 'bottom'});
      expect(polygon.left, 21);
      expect(polygon.top, 23);
    });

    test('polygon with exactBoundingBox false', () {
      final polygon = Polygon(
        [Point(10, 10), Point(20, 10), Point(20, 100)],
        {'exactBoundingBox': false, 'strokeWidth': 60},
      );
      final dimensions = polygon.$getNonTransformedDimensions();
      expect(dimensions.x, 70);
      expect(dimensions.y, 150);
    });

    test('polygon with exactBoundingBox true', () {
      final polygon = Polygon(
        [
          Point(10, 10),
          Point(10, 10),
          Point(20, 10),
          Point(20, 10),
          Point(20, 10),
          Point(20, 100),
          Point(10, 10),
        ],
        {'exactBoundingBox': true, 'strokeWidth': 60, 'stroke': 'blue'},
      );

      void expectSameDims(Point a, Point b) {
        expect(a.x, b.x);
        expect(a.y, b.y);
      }

      final limitedMiter = polygon.$getNonTransformedDimensions();
      expect(jsRound(limitedMiter.x), 74);
      expect(jsRound(limitedMiter.y), 123);
      expectSameDims(polygon.$getTransformedDimensions(), limitedMiter);

      polygon.set('strokeMiterLimit', 999);
      final miter = polygon.$getNonTransformedDimensions();
      expect(jsRound(miter.x), 74);
      expect(jsRound(miter.y), 662);
      expectSameDims(polygon.$getTransformedDimensions(), miter);

      polygon.set('strokeLineJoin', 'bevel');
      final bevel = polygon.$getNonTransformedDimensions();
      expect(jsRound(limitedMiter.x), 74);
      expect(jsRound(limitedMiter.y), 123);
      expectSameDims(polygon.$getTransformedDimensions(), bevel);

      polygon.set('strokeLineJoin', 'round');
      final round = polygon.$getNonTransformedDimensions();
      expect(jsRound(round.x), 70);
      expect(jsRound(round.y), 150);
      expectSameDims(polygon.$getTransformedDimensions(), round);
    });

    test('toSVG', () {
      final polygon = Polygon(getPoints(), {'fill': 'red', 'stroke': 'blue'});
      expect(
        polygon.toSVG(),
        '<g transform="matrix(1 0 0 1 15 17)"  >\n<polygon style="stroke: rgb(0,0,255); stroke-width: 1; stroke-dasharray: none; stroke-linecap: butt; stroke-dashoffset: 0; stroke-linejoin: miter; stroke-miterlimit: 4; fill: rgb(255,0,0); fill-rule: nonzero; opacity: 1;"  points="-5,-5 5,5" />\n</g>\n',
      );
    });

    test('fromObject', () async {
      final polygon = await Polygon.fromObject(REFERENCE_OBJECT);
      expect(polygon, isA<Polygon>());
      expect(polygon.toObject(), equals(REFERENCE_OBJECT));
    });

    test('fromElement without points', () async {
      final polygon = await Polygon.fromElement(createSVGElement('polygon'));
      expect(
        polygon.toObject(),
        equals({...REFERENCE_OBJECT, ...REFERENCE_EMPTY_OBJECT}),
      );
    });

    test('fromElement with points and custom attributes', () async {
      final polygonWithAttrs = await Polygon.fromElement(
        createSVGElement('polygon', {
          'points': '10,10 20,20 30,30 10,10',
          'fill': 'rgb(255,255,255)',
          'opacity': 0.34,
          'stroke-width': 3,
          'stroke': 'blue',
          'transform': 'translate(-10,-20) scale(2)',
          'stroke-dasharray': '5, 2',
          'stroke-linecap': 'round',
          'stroke-linejoin': 'bevel',
          'stroke-miterlimit': 5,
        }),
      );
      expect(polygonWithAttrs, isA<Polygon>());
      expect(
        polygonWithAttrs.toObject(),
        equals({
          ...REFERENCE_OBJECT,
          'width': 20,
          'height': 20,
          'fill': 'rgb(255,255,255)',
          'stroke': 'blue',
          'strokeWidth': 3,
          'strokeDashArray': [5, 2],
          'strokeLineCap': 'round',
          'strokeLineJoin': 'bevel',
          'strokeMiterLimit': 5,
          'opacity': 0.34,
          'points': [
            {'x': 10, 'y': 10},
            {'x': 20, 'y': 20},
            {'x': 30, 'y': 30},
            {'x': 10, 'y': 10},
          ],
          'top': 20,
          'left': 20,
        }),
      );
    });

    test('_calcDimensions with object options', () {
      final polygon = Polygon(getPoints(), {
        'scaleX': 2,
        'scaleY': 3,
        'skewX': 20,
        'skewY': 30,
        'strokeWidth': 20,
        'strokeMiterLimit': 10,
        'strokeUniform': false,
        'strokeLineJoin': 'miter',
        'exactBoundingBox': true,
      });
      final d = polygon.$calcDimensions();
      expect(d.left, closeTo(10.485714075442775, 1e-9));
      expect(d.top, closeTo(14.784917784669414, 1e-9));
      expect(d.width, closeTo(27.707709196083425, 1e-9));
      expect(d.height, closeTo(21.750672506349947, 1e-9));
      expect(d.pathOffset, pointClose(14.999999999999998, 17.000000000000004));
      expect(d.strokeOffset, pointClose(11.966623726115365, 8.965754721680533));
      expect(d.strokeDiff, pointClose(23.933247452230738, 17.931509443361065));
    });

    test('_calcDimensions with custom options', () {
      final polygon = Polygon(getPoints(), {
        'scaleX': 2,
        'scaleY': 3,
        'skewX': 20,
        'skewY': 30,
        'strokeWidth': 20,
        'strokeMiterLimit': 10,
        'strokeUniform': false,
        'strokeLineJoin': 'miter',
        'exactBoundingBox': true,
      });
      final d = polygon.$calcDimensions({
        'scaleX': 4,
        'scaleY': 2,
        'skewX': 0,
        'skewY': 20,
        'strokeWidth': 10,
        'strokeMiterLimit': 20,
        'strokeUniform': true,
        'strokeLineJoin': 'miter',
        'exactBoundingBox': true,
      });
      expect(d.left, closeTo(9.440983005625053, 1e-9));
      expect(d.top, closeTo(13.60709991156367, 1e-9));
      expect(d.width, closeTo(11.118033988749893, 1e-9));
      expect(d.height, closeTo(17.704907204858728, 1e-9));
      expect(d.pathOffset, pointClose(6.825391045997646, 18.518912156261834));
      expect(
          d.strokeOffset, pointClose(1.1180339887498931, 6.097807293295057));
      expect(
          d.strokeDiff, pointClose(2.2360679774997863, 12.195614586590114));
    });
  });
}
