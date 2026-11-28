// Port of fabric.js `src/canvas/StaticCanvas.spec.ts` (viable subset).
//
// Differences from the TS spec:
// * TS replaces `canvas.requestRenderAll` per instance to count renders; Dart
//   can't patch methods, so [_CountingCanvas] overrides it.
// * Tests needing image loading / node-canvas / snapshot files are omitted.
@TestOn('browser')
library;

import 'dart:convert';

import 'package:fabric_dart/src/canvas/static_canvas.dart';
import 'package:fabric_dart/src/config.dart';
import 'package:fabric_dart/src/constants.dart' show VERSION;
import 'package:fabric_dart/src/gradient/gradient.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/shapes/circle.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:fabric_dart/src/shapes/rect.dart';
import 'package:fabric_dart/src/typedefs.dart';
import 'package:test/test.dart';

import '../support/matchers.dart';

/// TS `makeRect` from `test/utils.ts`.
Rect makeRect([Map<String, dynamic> options = const {}]) =>
    Rect({'width': 10, 'height': 10, ...options});

class _CountingCanvas extends StaticCanvas {
  _CountingCanvas([super.el, super.options]);

  bool countRenders = false;
  int renderAllCount = 0;

  @override
  void requestRenderAll() {
    if (countRenders) {
      renderAllCount++;
      return;
    }
    super.requestRenderAll();
  }
}

const String CANVAS_SVG =
    '<?xml version="1.0" encoding="UTF-8" standalone="no" ?>\n<!DOCTYPE svg PUBLIC "-//W3C//DTD SVG 1.1//EN" "http://www.w3.org/Graphics/SVG/1.1/DTD/svg11.dtd">\n'
    '<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" version="1.1" width="200" height="200" viewBox="0 0 200 200" xml:space="preserve">\n<desc>Created with Fabric.js '
    '$VERSION'
    '</desc>\n<defs>\n</defs>\n</svg>';

const String CANVAS_SVG_VIEWBOX =
    '<?xml version="1.0" encoding="UTF-8" standalone="no" ?>\n<!DOCTYPE svg PUBLIC "-//W3C//DTD SVG 1.1//EN" "http://www.w3.org/Graphics/SVG/1.1/DTD/svg11.dtd">\n'
    '<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" version="1.1" width="200" height="200" viewBox="100 100 300 300" xml:space="preserve">\n<desc>Created with Fabric.js '
    '$VERSION'
    '</desc>\n<defs>\n</defs>\n</svg>';

final Map<String, dynamic> RECT_JSON = {
  'version': VERSION,
  'objects': [
    {
      'type': 'Rect',
      'version': VERSION,
      'originX': 'center',
      'originY': 'center',
      'left': 0,
      'top': 0,
      'width': 10,
      'height': 10,
      'fill': 'rgb(0,0,0)',
      'stroke': null,
      'strokeWidth': 1,
      'strokeDashArray': null,
      'strokeLineCap': 'butt',
      'strokeDashOffset': 0,
      'strokeLineJoin': 'miter',
      'strokeUniform': false,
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
      'rx': 0,
      'ry': 0,
    },
  ],
  'background': '#ff5555',
  'overlay': 'rgba(0,0,0,0.2)',
};

/// JSON round trip so numbers compare like in JS (`10.0` == `10`).
Object? _json(Object? value) => jsonDecode(jsonEncode(value));

void main() {
  late _CountingCanvas canvas;
  late _CountingCanvas canvas2;

  setUp(() {
    canvas = _CountingCanvas(null, {
      'renderOnAddRemove': false,
      'enableRetinaScaling': false,
      'width': 200,
      'height': 200,
    });
    canvas2 = _CountingCanvas(null, {
      'renderOnAddRemove': false,
      'enableRetinaScaling': false,
      'width': 200,
      'height': 200,
    });
  });

  tearDown(() {
    canvas.cancelRequestedRender();
    canvas2.cancelRequestedRender();
    config.configure({'devicePixelRatio': 1});
  });

  test('toBlob', () async {
    final c = StaticCanvas(null, {'width': 300, 'height': 300});
    final blob = await c.toBlob();
    expect(blob, isNotNull);
    expect(blob!.type, 'image/png');
    c.cancelRequestedRender();
  });

  test('prevents multiple canvas initialization', () {
    final c = StaticCanvas();
    expect(c.lowerCanvasEl, isNotNull);
    expect(() => StaticCanvas(c.lowerCanvasEl), throwsA(anything));
    c.cancelRequestedRender();
  });

  test('has correct initial properties', () {
    final c = StaticCanvas();
    expect(c.hasProperty('backgroundColor'), isTrue);
    expect(c.hasProperty('overlayColor'), isTrue);
    expect(c.hasProperty('includeDefaultValues'), isTrue);
    expect(c.$objects, isEmpty);
    expect(c.includeDefaultValues, isTrue);
    expect(c.renderOnAddRemove, isTrue);
    expect(c.controlsAboveOverlay, isFalse);
    expect(c.allowTouchScrolling, isFalse);
    expect(c.imageSmoothingEnabled, isTrue);
    expect(c.backgroundVpt, isTrue);
    expect(c.overlayVpt, isTrue);
    expect(identical(c.viewportTransform, canvas2.viewportTransform), isFalse);
    c.cancelRequestedRender();
  });

  test('getObjects / getElement / item', () {
    expect(canvas.getObjects(), isEmpty);
    expect(identical(canvas.getElement(), canvas.lowerCanvasEl), isTrue);
    final rect = makeRect();
    canvas.add([rect]);
    expect(canvas.item(0), same(rect));
  });

  test('calculates offset correctly', () {
    final offset = canvas.calcOffset();
    expect(offset.left, isA<double>());
    expect(offset.top, isA<double>());
  });

  test('adds objects to the canvas', () {
    final rect1 = makeRect(), rect2 = makeRect();
    final rect3 = makeRect(), rect4 = makeRect();
    canvas.renderOnAddRemove = true;
    canvas.countRenders = true;

    expect(canvas.add([rect1]), 1);
    expect(canvas.item(0), same(rect1));
    expect(canvas.renderAllCount, 1);

    expect(canvas.add([rect2, rect3, rect4]), 4);
    expect(canvas.getObjects().length, 4);
    expect(canvas.renderAllCount, 2);

    canvas.add([]);
    expect(canvas.renderAllCount, 2);

    expect(canvas.item(1), same(rect2));
    expect(canvas.item(2), same(rect3));
    expect(canvas.item(3), same(rect4));
  });

  test('handles objects that belong to a different canvas', () {
    final rect1 = makeRect();
    final control = <String>[];
    canvas.on('object:added', (opt) {
      control.add('added:canvas:${identical(opt.target, rect1)}');
    });
    canvas.on('object:removed', (opt) {
      control.add('removed:canvas:${identical(opt.target, rect1)}');
    });
    canvas2.on('object:added', (opt) {
      control.add('added:canvas2:${identical(opt.target, rect1)}');
    });

    canvas.add([rect1]);
    expect(canvas.item(0), same(rect1));
    canvas2.add([rect1]);
    expect(canvas.item(0), isNull);
    expect(canvas.size(), 0);
    expect(canvas2.item(0), same(rect1));
    expect(control, [
      'added:canvas:true',
      'removed:canvas:true',
      'added:canvas2:true',
    ]);
  });

  test('respects renderOnAddRemove setting', () {
    canvas.renderOnAddRemove = false;
    canvas.countRenders = true;
    canvas.add([makeRect()]);
    expect(canvas.renderAllCount, 0);
    canvas.add([makeRect(), makeRect(), makeRect()]);
    expect(canvas.getObjects().length, 4);
    expect(canvas.renderAllCount, 0);
  });

  test('fires object:added events', () {
    final objectsAdded = <Object?>[];
    canvas.on('object:added', (e) => objectsAdded.add(e.target));
    final rect = Rect({'width': 10, 'height': 20});
    canvas.add([rect]);
    expect(objectsAdded[0], same(rect));
    final circle1 = Circle(), circle2 = Circle();
    canvas.add([circle1, circle2]);
    expect(objectsAdded[1], same(circle1));
    expect(objectsAdded[2], same(circle2));
    final circle3 = Circle();
    canvas.insertAt(2, [circle3]);
    expect(objectsAdded[3], same(circle3));
  });

  test('inserts objects at specified positions', () {
    final rect1 = makeRect(), rect2 = makeRect();
    canvas.add([rect1, rect2]);
    canvas.countRenders = true;
    canvas.renderOnAddRemove = true;
    final rect = makeRect();
    canvas.insertAt(1, [rect]);
    expect(canvas.renderAllCount, 1);
    expect(canvas.item(1), same(rect));
    canvas.insertAt(2, [rect]);
    expect(canvas.renderAllCount, 2);
    expect(canvas.item(2), same(rect));
  });

  test('removes objects correctly', () {
    final rect1 = makeRect(), rect2 = makeRect();
    final rect3 = makeRect(), rect4 = makeRect();
    canvas.add([rect1, rect2, rect3, rect4]);
    canvas.countRenders = true;
    canvas.renderOnAddRemove = true;
    expect(canvas.remove([rect1])[0], same(rect1));
    expect(canvas.item(0), same(rect2));
    canvas.remove([rect2, rect3]);
    expect(canvas.renderAllCount, 2);
    expect(canvas.item(0), same(rect4));
    canvas.remove([rect4]);
    expect(canvas.renderAllCount, 3);
    expect(canvas.isEmpty(), isTrue);
  });

  test('fires object:removed events', () {
    final objectsRemoved = <Object?>[];
    canvas.on('object:removed', (e) => objectsRemoved.add(e.target));
    final rect = Rect({'width': 10, 'height': 20});
    final circle1 = Circle(), circle2 = Circle();
    canvas.add([rect, circle1, circle2]);
    canvas.remove([rect]);
    expect(objectsRemoved[0], same(rect));
    expect(rect.canvas, isNull);
    canvas.remove([circle1, circle2]);
    expect(objectsRemoved[1], same(circle1));
    expect(objectsRemoved[2], same(circle2));
    expect(circle2.canvas, isNull);
    expect(canvas.isEmpty(), isTrue);
  });

  test('clears the canvas completely', () {
    final bg = Rect({'width': 10, 'height': 20});
    canvas.backgroundColor = '#FF0000';
    canvas.overlayColor = '#FF0000';
    canvas.backgroundImage = bg;
    canvas.overlayImage = bg;
    final objectsRemoved = <Object?>[];
    canvas.on('object:removed', (e) => objectsRemoved.add(e.target));
    final rect1 = makeRect(), rect2 = makeRect(), rect3 = makeRect();
    canvas.add([rect1, rect2, rect3]);
    canvas.clear();
    expect(canvas.getObjects(), isEmpty);
    expect(objectsRemoved, [same(rect1), same(rect2), same(rect3)]);
    expect(canvas.backgroundColor, '');
    expect(canvas.overlayColor, '');
    expect(canvas.backgroundImage, isNull);
    expect(canvas.overlayImage, isNull);
  });

  test('renderAll does not throw', () {
    canvas.add([
      makeRect({'fill': 'red'})
    ]);
    canvas.backgroundColor = 'blue';
    canvas.renderAll();
  });

  test('exports to canvas element of correct size', () {
    final canvasEl = canvas.toCanvasElement();
    expect(canvasEl.width, canvas.getWidth());
    expect(canvasEl.height, canvas.getHeight());
    final canvasEl2 = canvas.toCanvasElement(2);
    expect(canvasEl2.width, canvas.getWidth() * 2);
    expect(canvasEl2.height, canvas.getHeight() * 2);
  });

  test('generates data URL correctly', () {
    canvas.add([
      Rect({'width': 100, 'height': 100, 'fill': 'red', 'top': 0, 'left': 0}),
    ]);
    final dataURL = canvas.toDataURL();
    expect(dataURL.substring(0, 21), 'data:image/png;base64');
    expect(dataURL.substring(200, 210) != 'AAAAAAAAAA', isTrue);
  });

  test('generates JPEG data URL correctly', () {
    final dataURL = canvas.toDataURL(TDataUrlOptions(format: 'jpeg'));
    expect(dataURL.substring(0, 22), 'data:image/jpeg;base64');
  });

  test('centers objects', () {
    final rect = makeRect({'left': 102, 'top': 202});
    canvas.add([rect]);
    canvas.centerObjectH(rect);
    expect(rect.getCenterPoint().x, canvas.width / 2);
    canvas.centerObjectV(rect);
    expect(rect.getCenterPoint().y, canvas.height / 2);
    final rect2 = makeRect({'left': 102, 'top': 202});
    canvas.add([rect2]);
    canvas.centerObject(rect2);
    expect(rect2.getCenterPoint().y, canvas.height / 2);
    expect(rect2.getCenterPoint().x, canvas.width / 2);
  });

  test('centers objects in viewport both horizontally and vertically', () {
    final rect = makeRect({'left': 102, 'top': 202});
    const pan = 10.0;
    canvas.viewportTransform = [1, 0, 0, 1, 0, 0];
    canvas.add([rect]);
    canvas.viewportCenterObject(rect);
    expect(rect.getCenterPoint().y, canvas.height / 2);
    expect(rect.getCenterPoint().x, canvas.width / 2);
    canvas.setZoom(2);
    canvas.viewportCenterObject(rect);
    expect(rect.getCenterPoint().y, canvas.height / (2 * canvas.getZoom()));
    expect(rect.getCenterPoint().x, canvas.width / (2 * canvas.getZoom()));
    canvas.absolutePan(Point(pan, pan));
    canvas.viewportCenterObject(rect);
    expect(
        rect.getCenterPoint().y, (canvas.height / 2 + pan) / canvas.getZoom());
    expect(
        rect.getCenterPoint().x, (canvas.width / 2 + pan) / canvas.getZoom());
  });

  test('viewportCenterObjectH keeps top', () {
    final rect = makeRect({'left': 102, 'top': 202});
    canvas.add([rect]);
    final oldY = rect.top;
    canvas.viewportCenterObjectH(rect);
    expect(rect.getCenterPoint().x, canvas.width / 2);
    expect(rect.top, oldY);
  });

  test('generates SVG correctly', () {
    expect(canvas.toSVG(), equalsSVG(CANVAS_SVG));
  });

  test('supports different encodings in SVG (ISO-8859-1)', () {
    final svg = canvas.toSVG({'encoding': 'ISO-8859-1'});
    expect(svg, isNot(canvas.toSVG()));
    expect(
      svg,
      equalsSVG(
          CANVAS_SVG.replaceFirst('encoding="UTF-8"', 'encoding="ISO-8859-1"')),
    );
  });

  test('can generate SVG without preamble', () {
    final withPreamble = canvas.toSVG();
    final withoutPreamble = canvas.toSVG({'suppressPreamble': true});
    expect(withPreamble, isNot(withoutPreamble));
    expect(withoutPreamble.substring(0, 4), '<svg');
  });

  test('generates SVG with viewBox', () {
    final svg = canvas.toSVG({
      'viewBox': {'x': 100, 'y': 100, 'width': 300, 'height': 300},
    });
    expect(svg, equalsSVG(CANVAS_SVG_VIEWBOX));
  });

  test('handles reviver function', () {
    canvas.add([
      Rect({'width': 10, 'height': 10})
    ]);
    var count = 0;
    canvas.toSVG(null, (markup) {
      count++;
      return markup;
    });
    expect(count, greaterThan(0));
  });

  test('excludes objects marked with excludeFromExport from SVG', () {
    final rect = makeRect();
    rect.excludeFromExport = true;
    canvas.add([rect]);
    expect(canvas.toSVG(), equalsSVG(CANVAS_SVG));
  });

  test('converts canvas to JSON correctly', () {
    expect(jsonEncode(canvas), jsonEncode({'version': VERSION, 'objects': []}));
    canvas.backgroundColor = '#ff5555';
    canvas.overlayColor = 'rgba(0,0,0,0.2)';
    expect(_json(canvas.toJSON()), {
      'version': VERSION,
      'objects': [],
      'background': '#ff5555',
      'overlay': 'rgba(0,0,0,0.2)',
    });
    canvas.add([makeRect()]);
    expect(_json(canvas.toJSON()), _json(RECT_JSON));
  });

  test('handles custom properties in toObject', () {
    final rect = Rect({'width': 10, 'height': 20});
    rect.padding = 123;
    canvas.add([rect]);
    rect.set('foo', 'bar');
    canvas.set('bar', 'baz');
    final data = canvas.toObject(['padding', 'foo', 'bar', 'baz']);
    expect(data.containsKey('padding'), isFalse);
    expect(data.containsKey('foo'), isFalse);
    expect(data['bar'], 'baz');
    final obj = (data['objects'] as List)[0] as Map;
    expect(obj['padding'], 123);
    expect(obj['foo'], 'bar');
  });

  test('serializes to object correctly', () {
    expect(_json(canvas.toObject()), {'version': VERSION, 'objects': []});
    canvas.add([makeRect()]);
    expect(((canvas.toObject()['objects'] as List)[0] as Map)['type'], 'Rect');
  });

  test('respects includeDefaultValues setting', () {
    canvas.includeDefaultValues = false;
    canvas.add([makeRect()]);
    final cObject = canvas.toObject();
    expect(_json((cObject['objects'] as List)[0]), {
      'version': VERSION,
      'type': 'Rect',
      'width': 10,
      'height': 10,
      'top': 0,
      'left': 0,
    });
    canvas.includeDefaultValues = true;
  });

  test('respects excludeFromExport setting', () {
    final rect = makeRect(), rect2 = makeRect(), rect3 = makeRect();
    canvas.clear();
    canvas.add([rect, rect2, rect3]);
    expect((canvas.toObject()['objects'] as List).length, 3);
    rect.excludeFromExport = true;
    rect2.excludeFromExport = true;
    expect((canvas.toObject()['objects'] as List).length, 1);
  });

  test('respects excludeFromExport for background and overlay elements', () {
    final rect = makeRect(), rect2 = makeRect(), rect3 = makeRect();
    final bgColor = Gradient({
      'type': 'linear',
      'colorStops': [
        {'offset': 0, 'color': 'black'},
        {'offset': 1, 'color': 'white'},
      ],
    });
    canvas.backgroundImage = rect;
    canvas.overlayImage = rect2;
    canvas.backgroundColor = bgColor;
    canvas.overlayColor = 'red';
    canvas.add([rect3]);
    final rectToObject = rect.toObject();
    final rect2ToObject = rect2.toObject();
    final bgc2ToObject = bgColor.toObject();
    var canvasToObject = canvas.toObject();
    expect(_json(canvasToObject['backgroundImage']), _json(rectToObject));
    expect(_json(canvasToObject['overlayImage']), _json(rect2ToObject));
    expect(_json(canvasToObject['background']), _json(bgc2ToObject));
    expect(canvasToObject['overlay'], 'red');
    rect.excludeFromExport = true;
    rect2.excludeFromExport = true;
    bgColor.excludeFromExport = true;
    canvasToObject = canvas.toObject();
    expect(canvasToObject['backgroundImage'], isNull);
    expect(canvasToObject['overlayImage'], isNull);
    expect(canvasToObject['background'], isNull);
  });

  test('correctly reports if canvas is empty', () {
    expect(canvas.isEmpty(), isTrue);
    canvas.add([makeRect()]);
    expect(canvas.isEmpty(), isFalse);
  });

  test('restores renderOnAddRemove when loadFromJSON is rejected', () async {
    canvas.renderOnAddRemove = true;
    await expectLater(
      canvas.loadFromJSON({
        'objects': [
          {'type': 'UnregisteredExampleObject'},
        ],
      }),
      throwsA(anything),
    );
    expect(canvas.renderOnAddRemove, isTrue);
  });

  test('loads from JSON correctly', () async {
    await canvas.loadFromJSON(jsonEncode(RECT_JSON));
    expect(canvas.isEmpty(), isFalse);
    expect(canvas.getProperty('objects'), isNull);
    final obj = canvas.item(0)!;
    expect(obj.constructorType, 'Rect');
    expect(canvas.backgroundColor, '#ff5555');
    expect(canvas.overlayColor, 'rgba(0,0,0,0.2)');
    expect(obj.get('width'), 10);
    expect(obj.get('fill'), 'rgb(0,0,0)');
    expect(identical(obj.canvas, canvas), isTrue);
  });

  test('loads from JSON object with clipPath', () async {
    final json = canvas.toObject();
    json['clipPath'] = makeRect().toObject();
    await canvas.loadFromJSON(json);
    expect(canvas.clipPath, isA<FabricObject>());
  });

  test('stack order operations', () {
    final rect1 = makeRect(), rect2 = makeRect(), rect3 = makeRect();
    canvas.add([rect1, rect2, rect3]);
    canvas.sendObjectToBack(rect3);
    expect(canvas.item(0), same(rect3));
    canvas.bringObjectToFront(rect3);
    expect(canvas.item(2), same(rect3));
    canvas.sendObjectBackwards(rect3);
    expect(canvas.item(1), same(rect3));
    canvas.bringObjectForward(rect3);
    expect(canvas.item(2), same(rect3));
    canvas.moveObjectTo(rect3, 0);
    expect(canvas.item(0), same(rect3));
  });

  test('stack order change triggers render when renderOnAddRemove', () {
    final rect1 = makeRect(), rect2 = makeRect();
    canvas.add([rect1, rect2]);
    canvas.renderOnAddRemove = true;
    canvas.countRenders = true;
    canvas.bringObjectToFront(rect1);
    expect(canvas.renderAllCount, 1);
  });

  test('calculates complexity and string representation', () {
    expect(canvas.complexity(), 0);
    expect(canvas.toString(), '#<Canvas (0): { objects: 0 }>');
    canvas.add([makeRect()]);
    expect(canvas.complexity(), 1);
    expect(canvas.toString(), '#<Canvas (1): { objects: 1 }>');
    canvas.add([makeRect(), makeRect()]);
    expect(canvas.complexity(), 3);
  });

  test('clones canvas with all objects', () async {
    final c = StaticCanvas(null, {
      'renderOnAddRemove': false,
      'width': 10,
      'height': 10,
    });
    final rect = Rect();
    c.add([rect]);
    final cloned = await c.clone([]);
    expect(cloned, isA<StaticCanvas>());
    final clonedRect = cloned.getObjects()[0];
    expect(clonedRect.constructorType, 'Rect');
    expect(clonedRect.width, rect.width);
    expect(cloned.width, c.width);
  });

  test('clones canvas without data', () {
    final c = StaticCanvas(null, {
      'renderOnAddRemove': false,
      'width': 10,
      'height': 10,
    });
    c.add([Rect()]);
    c.backgroundColor = 'red';
    final cloned = c.cloneWithoutData();
    expect(cloned.getObjects(), isEmpty);
    expect(cloned.width, c.width);
    expect(cloned.backgroundColor, isNot('red'));
  });

  test('gets and sets width/height', () {
    expect(canvas.getWidth(), 200);
    canvas.setDimensions({'width': 444});
    expect(canvas.getWidth(), 444);
    expect(canvas.lowerCanvasEl!.style.width, '444px');
    canvas.setDimensions({'height': 765});
    expect(canvas.getHeight(), 765);
    expect(canvas.lowerCanvasEl!.style.height, '765px');
  });

  test('supports css-only dimension setting', () {
    canvas.setDimensions({'width': 123});
    canvas.setDimensions({'width': '100%'}, {'cssOnly': true});
    expect(canvas.lowerCanvasEl!.style.width, '100%');
    expect(canvas.getWidth(), 123);
    canvas.setDimensions({'width': 200, 'height': 200});
    canvas.setDimensions(
        {'width': '250px', 'height': '350px'}, {'cssOnly': true});
    expect(canvas.lowerCanvasEl!.style.width, '250px');
    expect(canvas.lowerCanvasEl!.style.height, '350px');
    expect(canvas.getWidth(), 200);
    expect(canvas.getHeight(), 200);
  });

  test('supports backstore-only dimension setting', () {
    canvas.setDimensions({'width': 200, 'height': 200});
    canvas
        .setDimensions({'width': 250, 'height': 350}, {'backstoreOnly': true});
    expect(canvas.lowerCanvasEl!.style.width, '200px');
    expect(canvas.lowerCanvasEl!.style.height, '200px');
    expect(canvas.getWidth(), 250);
    expect(canvas.getHeight(), 350);
  });

  test('sets viewport transform and zoom', () {
    expect(canvas.viewportTransform, [1, 0, 0, 1, 0, 0]);
    final vpt = <double>[2, 0, 0, 2, 50, 50];
    canvas.setViewportTransform(vpt);
    expect(canvas.viewportTransform, vpt);
    expect(canvas.getZoom(), 2);
    canvas.viewportTransform = [1, 0, 0, 1, 0, 0];
    canvas.setZoom(2);
    expect(canvas.getZoom(), 2);
  });

  test('zooms to specific point correctly', () {
    final point = Point(50, 50);
    canvas.zoomToPoint(point, 1);
    expect(canvas.viewportTransform, [1, 0, 0, 1, 0, 0]);
    canvas.zoomToPoint(point, 2);
    expect(canvas.viewportTransform, [2, 0, 0, 2, -50, -50]);
    canvas.zoomToPoint(point, 3);
    expect(canvas.viewportTransform, [3, 0, 0, 3, -100, -100]);
  });

  test('applies absolute and relative panning', () {
    final point = Point(50, 50);
    canvas.absolutePan(point);
    expect(canvas.viewportTransform, [1, 0, 0, 1, -50, -50]);
    canvas.absolutePan(point);
    expect(canvas.viewportTransform, [1, 0, 0, 1, -50, -50]);
    canvas.viewportTransform = [1, 0, 0, 1, 0, 0];
    final rel = Point(-50, -50);
    canvas.relativePan(rel);
    expect(canvas.viewportTransform, [1, 0, 0, 1, -50, -50]);
    canvas.relativePan(rel);
    expect(canvas.viewportTransform, [1, 0, 0, 1, -100, -100]);
  });

  test('gets canvas context correctly', () {
    expect(identical(canvas.getContext(), canvas.contextContainer), isTrue);
  });

  test('calculates viewport boundaries', () {
    canvas.calcViewportBoundaries();
    expect(canvas.vptCoords.tl.eq(Point(0, 0)), isTrue);
    expect(canvas.vptCoords.br.eq(Point(200, 200)), isTrue);
    canvas.setViewportTransform([2, 0, 0, 2, -60, 60]);
    expect(canvas.vptCoords.tl.eq(Point(30, -30)), isTrue);
    expect(canvas.vptCoords.tr.eq(Point(130, -30)), isTrue);
    expect(canvas.vptCoords.bl.eq(Point(30, 70)), isTrue);
    expect(canvas.vptCoords.br.eq(Point(130, 70)), isTrue);
    canvas.setViewportTransform([2, 0, 0, -2, -60, 60]);
    expect(canvas.vptCoords.tl.eq(Point(30, -70)), isTrue);
    expect(canvas.vptCoords.tr.eq(Point(130, -70)), isTrue);
    expect(canvas.vptCoords.bl.eq(Point(30, 30)), isTrue);
    expect(canvas.vptCoords.br.eq(Point(130, 30)), isTrue);
  });

  test('handles retina scaling correctly', () {
    canvas.enableRetinaScaling = true;
    config.configure({'devicePixelRatio': 1});
    expect(canvas.getRetinaScaling(), 1);
    config.configure({'devicePixelRatio': 2});
    expect(canvas.getRetinaScaling(), 2);
    canvas.enableRetinaScaling = false;
    expect(canvas.getRetinaScaling(), 1);
  });

  test('exports SVG with background color', () {
    final c = StaticCanvas();
    c.backgroundColor = 'red';
    expect(
      c.toSVG(),
      equalsSVG(
        '<?xml version="1.0" encoding="UTF-8" standalone="no" ?>\n<!DOCTYPE svg PUBLIC "-//W3C//DTD SVG 1.1//EN" "http://www.w3.org/Graphics/SVG/1.1/DTD/svg11.dtd">\n<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" version="1.1" width="300" height="150" viewBox="0 0 300 150" xml:space="preserve">\n<desc>Created with Fabric.js $VERSION</desc>\n<defs>\n</defs>\n<rect x="0" y="0" width="100%" height="100%" fill="red"></rect>\n</svg>',
      ),
    );
    c.cancelRequestedRender();
  });

  test('exports SVG with background, zoom and svgViewportTransformation', () {
    final c = StaticCanvas();
    c.backgroundColor = 'blue';
    c.svgViewportTransformation = true;
    c.viewportTransform = [3, 0, 0, 3, 60, 30];
    expect(
      c.toSVG(),
      equalsSVG(
        '<?xml version="1.0" encoding="UTF-8" standalone="no" ?>\n<!DOCTYPE svg PUBLIC "-//W3C//DTD SVG 1.1//EN" "http://www.w3.org/Graphics/SVG/1.1/DTD/svg11.dtd">\n<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" version="1.1" width="300" height="150" viewBox="-20 -10 100 50" xml:space="preserve">\n<desc>Created with Fabric.js $VERSION</desc>\n<defs>\n</defs>\n<rect x="0" y="0" width="100%" height="100%" fill="blue"></rect>\n</svg>',
      ),
    );
    c.cancelRequestedRender();
  });

  test('exports SVG with background gradient', () {
    final c = StaticCanvas();
    c.backgroundColor = Gradient({
      'type': 'linear',
      'colorStops': [
        {'offset': 0, 'color': 'black'},
        {'offset': 1, 'color': 'white'},
      ],
      'coords': {'x1': 0, 'x2': 300, 'y1': 0, 'y2': 0},
    });
    expect(
      c.toSVG(),
      equalsSVG(
        '<?xml version="1.0" encoding="UTF-8" standalone="no" ?>\n<!DOCTYPE svg PUBLIC "-//W3C//DTD SVG 1.1//EN" "http://www.w3.org/Graphics/SVG/1.1/DTD/svg11.dtd">\n<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" version="1.1" width="300" height="150" viewBox="0 0 300 150" xml:space="preserve">\n<desc>Created with Fabric.js $VERSION</desc>\n<defs>\n<linearGradient id="SVGID_0" gradientUnits="userSpaceOnUse" gradientTransform="matrix(1 0 0 1 0 0) matrix(1 0 0 1 -150 -75)"  x1="0" y1="0" x2="300" y2="0">\n<stop offset="0%" style="stop-color:black;"/>\n<stop offset="100%" style="stop-color:white;"/>\n</linearGradient>\n</defs>\n<rect transform="matrix(1 0 0 1 0 0) translate(150,75)" x="-150" y="-75" width="300" height="150" fill="url(#SVGID_0)"></rect>\n</svg>',
      ),
    );
    c.cancelRequestedRender();
  });

  test('exports SVG with background gradient and transforms', () {
    final c = StaticCanvas();
    c.viewportTransform = [1, 2, 3, 4, 5, 6];
    c.backgroundColor = Gradient({
      'type': 'linear',
      'gradientTransform': [0.2, 0.3, 0.4, 0.5, -3, -5],
      'colorStops': [
        {'offset': 0, 'color': 'black'},
        {'offset': 1, 'color': 'white'},
      ],
      'coords': {'x1': 0, 'x2': 300, 'y1': 0, 'y2': 0},
    });
    expect(
      c.toSVG(),
      equalsSVG(
        '<?xml version="1.0" encoding="UTF-8" standalone="no" ?>\n<!DOCTYPE svg PUBLIC "-//W3C//DTD SVG 1.1//EN" "http://www.w3.org/Graphics/SVG/1.1/DTD/svg11.dtd">\n<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" version="1.1" width="300" height="150" viewBox="-5 -1.5 300 37.5" xml:space="preserve">\n<desc>Created with Fabric.js $VERSION</desc>\n<defs>\n<linearGradient id="SVGID_0" gradientUnits="userSpaceOnUse" gradientTransform="matrix(1 2 3 4 5 6) matrix(0.2 0.3 0.4 0.5 -153 -23.75)"  x1="0" y1="0" x2="300" y2="0">\n<stop offset="0%" style="stop-color:black;"/>\n<stop offset="100%" style="stop-color:white;"/>\n</linearGradient>\n</defs>\n<rect transform="matrix(-2 1 1.5 -0.5 1 -2) translate(150,75)" x="-150" y="-75" width="300" height="150" fill="url(#SVGID_0)"></rect>\n</svg>',
      ),
    );
    c.cancelRequestedRender();
  });

  test('handles requestRenderAll and cancelRequestedRender correctly', () {
    final c = StaticCanvas();
    expect(c.nextRenderHandle, 0);
    c.requestRenderAll();
    expect(c.nextRenderHandle, isNot(0));
    c.cancelRequestedRender();
    expect(c.nextRenderHandle, 0);
  });

  test('dispose resolves true and destroys the canvas', () async {
    final c = StaticCanvas();
    c.add([makeRect()]);
    final result = await c.dispose();
    expect(result, isTrue);
    expect(c.destroyed, isTrue);
    expect(await c.dispose(), isFalse);
  });

  test('dispose waits for a pending render', () async {
    final c = StaticCanvas();
    c.requestRenderAll();
    expect(c.nextRenderHandle, isNot(0));
    final result = await c.dispose();
    expect(result, isTrue);
    expect(c.destroyed, isTrue);
  });
}
