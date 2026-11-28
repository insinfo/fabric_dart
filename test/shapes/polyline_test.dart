// Port of fabric.js `src/shapes/Polyline.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:fabric_dart/src/shapes/polygon.dart';
import 'package:fabric_dart/src/shapes/polyline.dart';
import 'package:test/test.dart';

import '../support/utils.dart';

final List<XY> points = [Point(2, 2), Point(12, 2), Point(12, 7)];

List<XY> getPoints() => [Point(10, 12), Point(20, 22)];

List<Map<String, dynamic>> pointMaps(List<XY> points) =>
    points.map((p) => <String, dynamic>{'x': p.x, 'y': p.y}).toList();

final Map<String, dynamic> REFERENCE_OBJECT =
    createReferenceObject('Polyline', {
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

Matcher pointEq(num x, num y) =>
    predicate<Point>((p) => p.x == x && p.y == y, 'Point($x, $y)');

void main() {
  group('Polyline', () {
    group('_calcDimensions and pathOffset', () {
      void expectDims(TPolylineDimensions dim,
          {required num left,
          required num top,
          required num width,
          required num height,
          required List<num> pathOffset,
          List<num>? strokeDiff,
          List<num>? strokeOffset}) {
        expect(dim.left, left);
        expect(dim.top, top);
        expect(dim.width, width);
        expect(dim.height, height);
        expect(dim.pathOffset, pointEq(pathOffset[0], pathOffset[1]));
        if (strokeDiff != null) {
          expect(dim.strokeDiff, pointEq(strokeDiff[0], strokeDiff[1]));
        }
        if (strokeOffset != null) {
          expect(dim.strokeOffset, pointEq(strokeOffset[0], strokeOffset[1]));
        }
      }

      test(
          'returns dimensions of the polyline regardless of transform or strokeWidth',
          () {
        final polyline = Polyline(points, {
          'scaleX': 2,
          'scaleY': 2,
          'angle': 5,
          'strokeWidth': 4,
        });
        expectDims(polyline.$calcDimensions(),
            left: 2,
            top: 2,
            width: 10,
            height: 5,
            pathOffset: [7, 4.5],
            strokeDiff: [0, 0],
            strokeOffset: [0, 0]);
      });

      test(
          'returns dimensions of the polyline regardless of transform or strokeWidth and skew',
          () {
        final polyline = Polyline(points, {
          'scaleX': 2,
          'scaleY': 2,
          'angle': 5,
          'strokeWidth': 4,
          'skewX': 10,
          'skewY': 5,
        });
        final dim = polyline.$calcDimensions();
        expectDims(dim,
            left: 2, top: 2, width: 10, height: 5, pathOffset: [7, 4.5]);
        expect(dim.strokeDiff, isA<Point>());
        expect(dim.strokeOffset, isA<Point>());
      });

      test('returns dimensions of the polyline exactBounds and no strokeWidth',
          () {
        final polyline = Polyline(points, {
          'scaleX': 2,
          'scaleY': 2,
          'angle': 5,
          'strokeWidth': 0,
          'exactBoundingBox': true,
        });
        expectDims(polyline.$calcDimensions(),
            left: 2,
            top: 2,
            width: 10,
            height: 5,
            pathOffset: [7, 4.5],
            strokeDiff: [0, 0],
            strokeOffset: [0, 0]);
      });

      test('returns dimensions of the polyline exactBounds and strokeWidth',
          () {
        final polyline = Polyline(points, {
          'scaleX': 2,
          'scaleY': 2,
          'angle': 5,
          'strokeWidth': 4,
          'exactBoundingBox': true,
        });
        expectDims(polyline.$calcDimensions(),
            left: 2,
            top: 0,
            width: 12,
            height: 7,
            pathOffset: [8, 3.5],
            strokeDiff: [4, 4],
            strokeOffset: [0, 4]);
      });

      test(
          'returns dimensions of the polyline exactBounds and strokeWidth with skew',
          () {
        final polyline = Polyline(points, {
          'scaleX': 2,
          'scaleY': 2,
          'angle': 5,
          'strokeWidth': 4,
          'skewX': 10,
          'exactBoundingBox': true,
        });
        final dim = polyline.$calcDimensions();
        expect(dim.left, 2);
        expect(dim.top, 0);
        expect(dim.width, 13.234288864959254);
        expect(dim.height, 7);
        expect(dim.pathOffset, pointEq(8, 3.5));
        expect(dim.strokeDiff, pointEq(4.70530792283386, 4));
        expect(dim.strokeOffset, pointEq(0.7053079228338603, 4));
      });
    });

    test('should safeguard passing points in options', () {
      final polyline = Polyline(points, {
        'points': [Point(1, 1)]
      });
      // toEqual(objectContaining({ points })) — deep equality.
      expect(pointMaps(polyline.points), equals(pointMaps(points)));
    });

    test('initializes constructor correctly', () {
      expect(Polyline.new, isNotNull);

      final polyline = Polyline(getPoints());
      expect(polyline, isA<Polyline>());
      expect(polyline, isA<FabricObject>());
      expect(polyline.constructorType, 'Polyline');
      expect(
        pointMaps(polyline.get('points') as List<XY>),
        equals([
          {'x': 10, 'y': 12},
          {'x': 20, 'y': 22},
        ]),
      );
    });

    test('positions with strokeWidth top-left and origins top-left', () {
      final polyline = Polyline(
          getPoints(), {'strokeWidth': 2, 'originX': 'left', 'originY': 'top'});
      expect(polyline.left, 9);
      expect(polyline.top, 11);
    });

    test('positions with strokeWidth top-left and origins center-center', () {
      final polyline = Polyline(getPoints(),
          {'strokeWidth': 2, 'originX': 'center', 'originY': 'center'});
      expect(polyline.left, 15);
      expect(polyline.top, 17);
    });

    test('positions with strokeWidth top-left and origins bottom-right', () {
      final polyline = Polyline(getPoints(),
          {'strokeWidth': 2, 'originX': 'right', 'originY': 'bottom'});
      expect(polyline.left, 21);
      expect(polyline.top, 23);
    });

    test('has complexity function', () {
      final polyline = Polyline(getPoints());
      expect(polyline.complexity, isA<Function>());
    });

    test('converts to object correctly', () {
      final polyline = Polyline(getPoints());
      expect(polyline.toObject, isA<Function>());

      expect({...polyline.toObject()}, equals(REFERENCE_OBJECT));
    });

    test('generates SVG correctly', () {
      final polyline = Polygon(getPoints(), {'fill': 'red', 'stroke': 'blue'});
      expect(polyline.toSVG, isA<Function>());
      expect(
        polyline.toSVG(),
        '<g transform="matrix(1 0 0 1 15 17)"  >\n<polygon style="stroke: rgb(0,0,255); stroke-width: 1; stroke-dasharray: none; stroke-linecap: butt; stroke-dashoffset: 0; stroke-linejoin: miter; stroke-miterlimit: 4; fill: rgb(255,0,0); fill-rule: nonzero; opacity: 1;"  points="-5,-5 5,5" />\n</g>\n',
      );
    });

    test('creates from object correctly', () async {
      expect(Polyline.fromObject, isA<Function>());
      final polyline = await Polyline.fromObject(REFERENCE_OBJECT);
      expect(polyline, isA<Polyline>());
      expect(polyline.toObject(), equals(REFERENCE_OBJECT));
    });

    test('creates from element without points nor strokeWidth', () async {
      expect(Polyline.fromElement, isA<Function>());
      final polyline = await Polyline.fromElement(
          createSVGElement('polyline', {'stroke-width': 0}));
      expect(
        polyline.toObject(),
        equals({
          ...REFERENCE_OBJECT,
          ...REFERENCE_EMPTY_OBJECT,
          'strokeWidth': 0,
        }),
      );
    });

    test(
        'creates from element without points but takes strokeWidth into account',
        () async {
      final polyline = await Polyline.fromElement(
          createSVGElement('polyline', {'stroke-width': 8}));
      expect(
        polyline.toObject(),
        equals({
          ...REFERENCE_OBJECT,
          ...REFERENCE_EMPTY_OBJECT,
          'left': 0,
          'top': 0,
          'strokeWidth': 8,
        }),
      );
    });

    test('creates from element with empty points', () async {
      final polyline = await Polyline.fromElement(
          createSVGElement('polyline', {'points': ''}));
      expect(
        polyline.toObject(),
        equals({
          ...REFERENCE_OBJECT,
          ...REFERENCE_EMPTY_OBJECT,
          'left': 0,
          'top': 0,
        }),
      );
    });

    test('creates from element with points and strokeWidth', () async {
      final polyline = await Polyline.fromElement(createSVGElement(
          'polyline', {'points': '10,12 20,22', 'stroke-width': 1}));
      expect(
        polyline.toObject(),
        equals({...REFERENCE_OBJECT, 'left': 15, 'top': 17}),
      );
    });

    test(
        'creates from element without strokeWidth with top-left on top-left point',
        () async {
      final polyline = await Polyline.fromElement(createSVGElement(
          'polyline', {'points': '10,12 20,22', 'stroke-width': 0}));
      expect(polyline, isA<Polyline>());
      expect(
        polyline.toObject(),
        equals({
          ...REFERENCE_OBJECT,
          'strokeWidth': 0,
          'left': 15,
          'top': 17,
        }),
      );
    });

    test('creates from element with strokeWidth and adjusts space for stroke',
        () async {
      final polyline = await Polyline.fromElement(
          createSVGElement('polyline', {'points': '10,12 20,22'}));
      expect(polyline, isA<Polyline>());
      expect(
        polyline.toObject(),
        equals({...REFERENCE_OBJECT, 'left': 15, 'top': 17}),
      );
    });

    test('creates from element with custom attributes', () async {
      final elPolylineWithAttrs = createSVGElement('polyline', {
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

      final polylineWithAttrs = await Polyline.fromElement(elPolylineWithAttrs);
      expect(
        polylineWithAttrs.toObject(),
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
          'left': 20,
          'top': 20,
        }),
      );
    });
  });
}
