// Dart-only smoke test (no TS counterpart): renders every shape of area E on
// a real canvas so that the `$render` / `$renderFill` code paths run in the
// browser.
@TestOn('browser')
library;

import 'package:fabric_dart/src/canvas/static_canvas.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/shapes/circle.dart';
import 'package:fabric_dart/src/shapes/ellipse.dart';
import 'package:fabric_dart/src/shapes/image.dart';
import 'package:fabric_dart/src/shapes/line.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:fabric_dart/src/shapes/path.dart';
import 'package:fabric_dart/src/shapes/polygon.dart';
import 'package:fabric_dart/src/shapes/polyline.dart';
import 'package:fabric_dart/src/shapes/rect.dart';
import 'package:fabric_dart/src/shapes/triangle.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

void main() {
  test('renders all shapes without errors', () {
    final canvas = StaticCanvas(null, {'width': 300, 'height': 300});
    final source = web.document.createElement('canvas') as web.HTMLCanvasElement
      ..width = 20
      ..height = 20;
    final shapes = <FabricObject>[
      Rect({'width': 50, 'height': 40, 'rx': 5, 'fill': 'red'}),
      Circle({'radius': 20, 'endAngle': 270, 'stroke': 'blue'}),
      Ellipse({'rx': 30, 'ry': 10, 'objectCaching': false}),
      Triangle({'fill': 'green'}),
      Line([0, 0, 50, 50], {'stroke': 'black'}),
      Polyline([Point(0, 0), Point(10, 20), Point(30, 5)], {'stroke': 'red'}),
      Polygon([
        Point(0, 0),
        Point(10, 20),
        Point(30, 5)
      ], {
        'exactBoundingBox': true,
        'strokeWidth': 4,
        'stroke': 'red',
      }),
      Path('M 0 0 L 10 10 Q 20 0 30 10 C 40 20 50 0 60 10 z'),
      FabricImage(source, {'stroke': 'red', 'strokeWidth': 2, 'cropX': 2}),
    ];
    canvas.add(shapes);
    expect(() => canvas.renderAll(), returnsNormally);
    expect(canvas.getObjects().length, shapes.length);
  });
}
