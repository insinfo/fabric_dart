// Port of fabric.js `src/shapes/Polygon.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:fabric_dart/src/shapes/polygon.dart';
import 'package:fabric_dart/src/shapes/polyline.dart';
import 'package:test/test.dart';

import '../support/matchers.dart';
import '../support/utils.dart';

List<XY> getPoints() => [Point(10, 12), Point(20, 22)];

/// Serialized form of [getPoints] (`{x, y}` literals in the TS).
List<Map<String, dynamic>> getPointMaps() => [
      {'x': 10, 'y': 12},
      {'x': 20, 'y': 22},
    ];

List<Map<String, dynamic>> pointMaps(List<XY> points) =>
    points.map((p) => <String, dynamic>{'x': p.x, 'y': p.y}).toList();

final Map<String, dynamic> REFERENCE_OBJECT = createReferenceObject('Polygon', {
  'left': 15,
  'top': 17,
  'width': 10,
  'height': 10,
  'points': getPointMaps(),
});

const Map<String, dynamic> REFERENCE_EMPTY_OBJECT = {
  'points': [],
  'width': 0,
  'height': 0,
  'top': 0,
  'left': 0,
};

void main() {
  group('Polygon', () {
    test('constructor', () {
      expect(Polygon.new, isNotNull, reason: 'Polygon class should exist');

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
      final polygon = Polygon(
          getPoints(), {'strokeWidth': 2, 'originX': 'left', 'originY': 'top'});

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

      final limitedMiter = polygon.$getNonTransformedDimensions();

      expect(jsRound(limitedMiter.x), 74, reason: 'limited miter x');
      expect(jsRound(limitedMiter.y), 123, reason: 'limited miter y');
      expect(polygon.$getTransformedDimensions(),
          equalsPoint(limitedMiter.x, limitedMiter.y));

      polygon.set('strokeMiterLimit', 999);
      final miter = polygon.$getNonTransformedDimensions();

      expect(jsRound(miter.x), 74, reason: 'miter x');
      expect(jsRound(miter.y), 662, reason: 'miter y');
      expect(
          polygon.$getTransformedDimensions(), equalsPoint(miter.x, miter.y));

      polygon.set('strokeLineJoin', 'bevel');
      final bevel = polygon.$getNonTransformedDimensions();

      expect(jsRound(limitedMiter.x), 74, reason: 'bevel x');
      expect(jsRound(limitedMiter.y), 123, reason: 'bevel y');
      expect(
          polygon.$getTransformedDimensions(), equalsPoint(bevel.x, bevel.y));

      polygon.set('strokeLineJoin', 'round');
      final round = polygon.$getNonTransformedDimensions();

      expect(jsRound(round.x), 70, reason: 'round x');
      expect(jsRound(round.y), 150, reason: 'round y');
      expect(
          polygon.$getTransformedDimensions(), equalsPoint(round.x, round.y));
    });

    test('polygon with exactBoundingBox true and skew', () {
      final polygon = Polygon(
        [Point(10, 10), Point(20, 10), Point(20, 100)],
        {
          'exactBoundingBox': true,
          'strokeWidth': 60,
          'stroke': 'blue',
          'skewX': 30,
          'skewY': 45,
        },
      );

      final limitedMiter = polygon.$getNonTransformedDimensions();

      expect(jsRound(limitedMiter.x), 185, reason: 'limited miter x');
      expect(jsRound(limitedMiter.y), 194, reason: 'limited miter y');
      expect(polygon.$getTransformedDimensions(),
          equalsPoint(limitedMiter.x, limitedMiter.y));

      polygon.set('strokeMiterLimit', 999);
      final miter = polygon.$getNonTransformedDimensions();

      expect(jsRound(miter.x), 498, reason: 'miter x');
      expect(jsRound(miter.y), 735, reason: 'miter y');
      expect(
          polygon.$getTransformedDimensions(), equalsPoint(miter.x, miter.y));

      polygon.set('strokeLineJoin', 'bevel');
      final bevel = polygon.$getNonTransformedDimensions();

      expect(jsRound(limitedMiter.x), 185, reason: 'bevel x');
      expect(jsRound(limitedMiter.y), 194, reason: 'bevel y');
      expect(
          polygon.$getTransformedDimensions(), equalsPoint(bevel.x, bevel.y));

      polygon.set('strokeLineJoin', 'round');
      final round = polygon.$getNonTransformedDimensions();

      // WRONG value! was buggy when writing test
      expect(jsRound(round.x), 170, reason: 'round x');
      expect(jsRound(round.y), 185, reason: 'round y');
      expect(
          polygon.$getTransformedDimensions(), equalsPoint(round.x, round.y));
    },
        skip: '`it.todo` no TS: o caso não é executado upstream '
            '(valores esperados sabidamente errados).');

    test('complexity', () {
      final polygon = Polygon(getPoints());

      expect(polygon.complexity, isA<Function>());
    });

    test('toObject', () {
      final polygon = Polygon(getPoints());

      expect(polygon.toObject, isA<Function>());

      expect(
        {...polygon.toObject(), 'points': getPointMaps()},
        equals(REFERENCE_OBJECT),
      );
    });

    test('toSVG', () {
      final polygon = Polygon(getPoints(), {'fill': 'red', 'stroke': 'blue'});

      expect(polygon.toSVG, isA<Function>());

      const EXPECTED_SVG =
          '<g transform="matrix(1 0 0 1 15 17)"  >\n<polygon style="stroke: rgb(0,0,255); stroke-width: 1; stroke-dasharray: none; stroke-linecap: butt; stroke-dashoffset: 0; stroke-linejoin: miter; stroke-miterlimit: 4; fill: rgb(255,0,0); fill-rule: nonzero; opacity: 1;"  points="-5,-5 5,5" />\n</g>\n';

      expect(polygon.toSVG(), EXPECTED_SVG);
    });

    test('fromObject', () async {
      expect(Polygon.fromObject, isA<Function>());

      final polygon = await Polygon.fromObject(REFERENCE_OBJECT);

      expect(polygon, isA<Polygon>());
      expect(polygon.toObject(), equals(REFERENCE_OBJECT));
    });

    test('fromElement without points', () async {
      expect(Polygon.fromElement, isA<Function>());

      final elPolygonWithoutPoints =
          createSVGElement('polygon', {'stroke-width': 0});

      final polygon = await Polygon.fromElement(elPolygonWithoutPoints);

      expect(
        polygon.toObject(),
        equals({
          ...REFERENCE_OBJECT,
          ...REFERENCE_EMPTY_OBJECT,
          'strokeWidth': 0,
        }),
      );
    });

    test('fromElement without points but strokeWidth', () async {
      final elPolygonWithoutPoints = createSVGElement('polygon');

      final polygon = await Polygon.fromElement(elPolygonWithoutPoints);

      expect(
        polygon.toObject(),
        equals({
          ...REFERENCE_OBJECT,
          ...REFERENCE_EMPTY_OBJECT,
          'left': 0,
          'top': 0,
        }),
      );
    });

    test('fromElement with empty points', () async {
      final elPolygonWithEmptyPoints =
          createSVGElement('polygon', {'points': ''});

      final polygon = await Polygon.fromElement(elPolygonWithEmptyPoints);

      expect(
        polygon.toObject(),
        equals({
          ...REFERENCE_OBJECT,
          ...REFERENCE_EMPTY_OBJECT,
          'left': 0,
          'top': 0,
        }),
      );
    });

    test('fromElement with points', () async {
      final elPolygon = createSVGElement('polygon', {'points': '10,12 20,22'});

      final polygon = await Polygon.fromElement(elPolygon);

      expect(polygon, isA<Polygon>());
      expect(
        polygon.toObject(),
        equals({
          ...REFERENCE_OBJECT,
          'points': [
            {'x': 10, 'y': 12},
            {'x': 20, 'y': 22},
          ],
          'left': 15,
          'top': 17,
        }),
      );
    });

    test('fromElement with points no strokewidth', () async {
      final elPolygon = createSVGElement(
          'polygon', {'points': '10,12 20,22', 'stroke-width': 0});

      final polygon = await Polygon.fromElement(elPolygon);

      expect(polygon, isA<Polygon>());
      expect(
        polygon.toObject(),
        equals({
          ...REFERENCE_OBJECT,
          'strokeWidth': 0,
          'points': [
            {'x': 10, 'y': 12},
            {'x': 20, 'y': 22},
          ],
          'left': 15,
          'top': 17,
        }),
      );
    });

    test('fromElement with points and custom attributes', () async {
      final elPolygonWithAttrs = createSVGElement('polygon', {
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
      });

      final polygonWithAttrs = await Polygon.fromElement(elPolygonWithAttrs);

      final expectedPoints = [
        {'x': 10, 'y': 10},
        {'x': 20, 'y': 20},
        {'x': 30, 'y': 30},
        {'x': 10, 'y': 10},
      ];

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
          'points': expectedPoints,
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

      // Types
      expect(d.left, isA<double>());
      expect(d.top, isA<double>());
      expect(d.width, isA<double>());
      expect(d.height, isA<double>());
      expect(d.pathOffset, isA<Point>());
      expect(d.strokeOffset, isA<Point>());
      expect(d.strokeDiff, isA<Point>());

      // Values
      expect(d.left, 10.485714075442775);
      expect(d.top, 14.784917784669414);
      expect(d.width, 27.707709196083425);
      expect(d.height, 21.750672506349947);
      expect(d.pathOffset, equalsPoint(14.999999999999998, 17.000000000000004));
      expect(
          d.strokeOffset, equalsPoint(11.966623726115365, 8.965754721680533));
      expect(d.strokeDiff, equalsPoint(23.933247452230738, 17.931509443361065));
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

      const customOptions = {
        'scaleX': 4,
        'scaleY': 2,
        'skewX': 0,
        'skewY': 20,
        'strokeWidth': 10,
        'strokeMiterLimit': 20,
        'strokeUniform': true,
        'strokeLineJoin': 'miter',
        'exactBoundingBox': true,
      };

      final d = polygon.$calcDimensions(customOptions);

      // Types
      expect(d.left, isA<double>());
      expect(d.top, isA<double>());
      expect(d.width, isA<double>());
      expect(d.height, isA<double>());
      expect(d.pathOffset, isA<Point>());
      expect(d.strokeOffset, isA<Point>());
      expect(d.strokeDiff, isA<Point>());

      // Values
      expect(d.left, 9.440983005625053);
      expect(d.top, 13.60709991156367);
      expect(d.width, 11.118033988749893);
      expect(d.height, 17.704907204858728);
      expect(d.pathOffset, equalsPoint(6.825391045997646, 18.518912156261834));
      expect(
          d.strokeOffset, equalsPoint(1.1180339887498931, 6.097807293295057));
      expect(d.strokeDiff, equalsPoint(2.2360679774997863, 12.195614586590114));
    });
  });
}
