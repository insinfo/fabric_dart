// Port of fabric.js `src/canvas/StaticCanvas.spec.ts`
// (fixtures from `src/canvas/StaticCanvas.fixtures.ts`).
//
// PORT NOTES:
// * TS replaces `canvas.requestRenderAll` per instance to count renders; Dart
//   can't patch methods, so [_CountingCanvas] exposes an overridable hook that
//   the `setUp` resets (TS `beforeEach` restores the prototype method).
// * TS rest parameters (`add(a, b)`, `remove(a, b)`, `insertAt(i, a)`) take a
//   `List` in Dart; `undefined` is `null`.
// * `obj.constructor.type` -> `obj.constructorType`.
// * `vi.fn()` -> manual call recorders.
@TestOn('browser')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:math' as math;

import 'package:fabric_dart/src/canvas/canvas.dart';
import 'package:fabric_dart/src/canvas/static_canvas.dart';
import 'package:fabric_dart/src/config.dart';
import 'package:fabric_dart/src/constants.dart' show VERSION;
import 'package:fabric_dart/src/env/index.dart';
import 'package:fabric_dart/src/gradient/gradient.dart';
import 'package:fabric_dart/src/pattern/pattern.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/shapes/circle.dart';
import 'package:fabric_dart/src/shapes/ellipse.dart';
import 'package:fabric_dart/src/shapes/group.dart';
import 'package:fabric_dart/src/shapes/image.dart';
import 'package:fabric_dart/src/shapes/line.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:fabric_dart/src/shapes/path.dart';
import 'package:fabric_dart/src/shapes/polygon.dart';
import 'package:fabric_dart/src/shapes/polyline.dart';
import 'package:fabric_dart/src/shapes/rect.dart';
import 'package:fabric_dart/src/shapes/text/text.dart';
import 'package:fabric_dart/src/shapes/triangle.dart';
import 'package:fabric_dart/src/typedefs.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

import '../support/matchers.dart';
import '../support/utils.dart';

// ---------------------------------------------------------------------------
// StaticCanvas.fixtures.ts

const String version = VERSION;

const String CANVAS_SVG =
    '<?xml version="1.0" encoding="UTF-8" standalone="no" ?>\n<!DOCTYPE svg PUBLIC "-//W3C//DTD SVG 1.1//EN" "http://www.w3.org/Graphics/SVG/1.1/DTD/svg11.dtd">\n'
    '<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" version="1.1" width="200" height="200" viewBox="0 0 200 200" xml:space="preserve">\n<desc>Created with Fabric.js '
    '$version'
    '</desc>\n<defs>\n</defs>\n</svg>';

const String CANVAS_SVG_VIEWBOX =
    '<?xml version="1.0" encoding="UTF-8" standalone="no" ?>\n<!DOCTYPE svg PUBLIC "-//W3C//DTD SVG 1.1//EN" "http://www.w3.org/Graphics/SVG/1.1/DTD/svg11.dtd">\n'
    '<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" version="1.1" width="200" height="200" viewBox="100 100 300 300" xml:space="preserve">\n<desc>Created with Fabric.js '
    '$version'
    '</desc>\n<defs>\n</defs>\n</svg>';

const Map<String, dynamic> _RECT_OBJECT = {
  'type': 'Rect',
  'version': version,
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
};

const Map<String, dynamic> RECT_JSON = {
  'version': version,
  'objects': [_RECT_OBJECT],
  'background': '#ff5555',
  'overlay': 'rgba(0,0,0,0.2)',
};

const Map<String, dynamic> PATH_DATALESS_JSON = {
  'version': version,
  'objects': [
    {
      'type': 'Path',
      'version': version,
      'originX': 'center',
      'originY': 'center',
      'left': 200,
      'top': 200,
      'width': 200,
      'height': 200,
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
      'sourcePath': 'http://example.com/',
    },
  ],
};

const List<List<Object>> _PATH_DATA = [
  ['M', 18.511, 13.99],
  ['c', 0, 0, -2.269, -4.487, -12.643, 4.411],
  ['c', 0, 0, 4.824, -14.161, 19.222, -9.059],
  ['l', 0.379, -2.1],
  ['c', -0.759, -0.405, -1.375, -1.139, -1.645, -2.117],
  ['c', -0.531, -1.864, 0.371, -3.854, 1.999, -4.453],
  ['c', 0.312, -0.118, 0.633, -0.169, 0.953, -0.169],
  ['c', 1.299, 0, 2.514, 0.953, 2.936, 2.455],
  ['c', 0.522, 1.864, -0.372, 3.854, -1.999, 4.453],
  ['c', -0.229, 0.084, -0.464, 0.127, -0.692, 0.152],
  ['l', -0.379, 2.37],
  ['c', 1.146, 0.625, 2.024, 1.569, 2.674, 2.758],
  ['c', 3.213, 2.514, 8.561, 4.184, 11.774, -8.232],
  ['c', 0, 0, 0.86, 16.059, -12.424, 14.533],
  ['c', 0.008, 2.859, 0.615, 5.364, -0.076, 8.224],
  ['c', 8.679, 3.146, 15.376, 14.389, 17.897, 18.168],
  ['l', 2.497, -2.151],
  ['l', 1.206, 1.839],
  ['l', -3.889, 3.458],
  ['C', 46.286, 48.503, 31.036, 32.225, 22.72, 35.81],
  ['c', -1.307, 2.851, -3.56, 6.891, -7.481, 8.848],
  ['c', -4.689, 2.336, -9.084, -0.802, -11.277, -2.868],
  ['l', -1.948, 3.104],
  ['l', -1.628, -1.333],
  ['l', 3.138, -4.689],
  ['c', 0.025, 0, 9, 1.932, 9, 1.932],
  ['c', 0.877, -9.979, 2.893, -12.905, 4.942, -15.621],
  ['C', 17.878, 21.775, 18.713, 17.397, 18.511, 13.99],
  ['z'],
];

const Map<String, dynamic> PATH_JSON = {
  'version': version,
  'objects': [
    {
      'type': 'path',
      'version': version,
      'originX': 'center',
      'originY': 'center',
      'left': 268,
      'top': 266,
      'width': 51,
      'height': 49,
      'fill': 'rgb(0,0,0)',
      'stroke': null,
      'strokeWidth': 1,
      'scaleX': 1,
      'scaleY': 1,
      'angle': 0,
      'flipX': false,
      'flipY': false,
      'opacity': 1,
      'path': _PATH_DATA,
    },
  ],
  'background': '#ff5555',
  'overlay': 'rgba(0,0,0,0.2)',
};

const Map<String, dynamic> PATH_WITHOUT_DEFAULTS_JSON = {
  'version': version,
  'objects': [
    {
      'type': 'path',
      'version': version,
      'left': 268,
      'top': 266,
      'width': 51,
      'height': 49,
      'path': _PATH_DATA,
    },
  ],
  'background': '#ff5555',
  'overlay': 'rgba(0,0,0,0.2)',
};

final Map<String, dynamic> RECT_JSON_WITH_PADDING = {
  'version': version,
  'objects': [
    {
      ...Map<String, dynamic>.of(_RECT_OBJECT)..['height'] = 20,
      'padding': 123,
      'foo': 'bar',
    },
  ],
};

/// TS: `IMG_SRC` (the gif served by the test runner from `test/fixtures`).
final String IMG_SRC =
    Uri.base.resolve('../fixtures/test_image.gif').toString();
const int IMG_WIDTH = 276;
const int IMG_HEIGHT = 110;

final Map<String, dynamic> REFERENCE_IMG_OBJECT = {
  'version': version,
  'type': 'Image',
  'originX': 'center',
  'originY': 'center',
  'left': IMG_WIDTH / 2,
  'top': IMG_HEIGHT / 2,
  'width': IMG_WIDTH,
  'height': IMG_HEIGHT,
  'fill': 'rgb(0,0,0)',
  'stroke': null,
  'strokeWidth': 0,
  'strokeDashArray': null,
  'strokeDashOffset': 0,
  'strokeLineCap': 'butt',
  'strokeLineJoin': 'miter',
  'strokeMiterLimit': 4,
  'scaleX': 1,
  'scaleY': 1,
  'angle': 0,
  'flipX': false,
  'flipY': false,
  'opacity': 1,
  'src': IMG_SRC,
  'shadow': null,
  'visible': true,
  'backgroundColor': '',
  'filters': [],
  'fillRule': 'nonzero',
  'paintFirst': 'fill',
  'globalCompositeOperation': 'source-over',
  'crossOrigin': null,
  'skewX': 0,
  'skewY': 0,
  'cropX': 0,
  'cropY': 0,
  'strokeUniform': false,
};

// ---------------------------------------------------------------------------
// helpers

class _CountingCanvas extends StaticCanvas {
  _CountingCanvas([super.el, super.options]);

  /// Stand-in for the TS `canvas.requestRenderAll = countRenderAll` patch.
  void Function()? requestRenderAllOverride;

  @override
  void requestRenderAll() {
    final override = requestRenderAllOverride;
    if (override != null) {
      override();
      return;
    }
    super.requestRenderAll();
  }
}

/// JSON round trip so numbers compare like in JS (`10.0` == `10`).
Object? _json(Object? value) => jsonDecode(jsonEncode(value));

void _expectPoint(Point p, num x, num y) {
  expect([p.x, p.y], equals([x, y]));
}

FabricImage createImageStub() =>
    FabricImage(_createImageElement(), {'width': 0, 'height': 0});

web.HTMLImageElement _createImageElement() =>
    getFabricDocument().createElement('img') as web.HTMLImageElement;

Future<FabricImage> createImageObject() {
  final completer = Completer<FabricImage>();
  final elImage = _createImageElement();
  elImage.width = IMG_WIDTH;
  elImage.height = IMG_HEIGHT;
  elImage.onload = ((web.Event _) {
    completer.complete(
        FabricImage(elImage, {'left': IMG_WIDTH / 2, 'top': IMG_HEIGHT / 2}));
  }).toJS;
  elImage.src = IMG_SRC;
  return completer.future;
}

/// workaround for node-canvas sometimes producing images with width/height and
/// sometimes not
void fixImageDimension(Map<String, dynamic> imgObj) {
  if (imgObj['width'] == 0) imgObj['width'] = IMG_WIDTH;
  if (imgObj['height'] == 0) imgObj['height'] = IMG_HEIGHT;
}

/// Loads a data url in an `<img>` and resolves it once loaded.
Future<web.HTMLImageElement> _loadImg(String dataUrl) {
  final completer = Completer<web.HTMLImageElement>();
  final img = getFabricDocument().createElement('img') as web.HTMLImageElement;
  img.onload = ((web.Event _) => completer.complete(img)).toJS;
  img.src = dataUrl;
  return completer.future;
}

/// `vi.fn(async () => result)` replacement.
class _ValidatorMock {
  _ValidatorMock(this.result);
  final bool result;
  final List<String> calls = [];
  Future<bool> call(String url) async {
    calls.add(url);
    return result;
  }
}

Map<String, dynamic> _imageBackgroundJSON() {
  final serialized = _json(PATH_JSON) as Map<String, dynamic>;
  serialized['background'] = 'green';
  serialized['backgroundImage'] = {
    'type': 'image',
    'originX': 'left',
    'originY': 'top',
    'left': 13.6,
    'top': -1.4,
    'width': 3000,
    'height': 3351,
    'fill': 'rgb(0,0,0)',
    'stroke': null,
    'strokeWidth': 0,
    'strokeDashArray': null,
    'strokeLineCap': 'butt',
    'strokeDashOffset': 0,
    'strokeLineJoin': 'miter',
    'strokeMiterLimit': 4,
    'scaleX': 0.05,
    'scaleY': 0.05,
    'angle': 0,
    'flipX': false,
    'flipY': false,
    'opacity': 1,
    'shadow': null,
    'visible': true,
    'backgroundColor': '',
    'fillRule': 'nonzero',
    'globalCompositeOperation': 'source-over',
    'skewX': 0,
    'skewY': 0,
    'src': IMG_SRC,
    'filters': [],
    'crossOrigin': '',
  };
  return serialized;
}

/// Objects used by the reviver / excludeFromExport SVG cases.
class _SvgScene {
  _SvgScene({bool excludeFirstTwo = false})
      : circle = Circle({if (excludeFirstTwo) 'excludeFromExport': true}),
        rect = Rect({if (excludeFirstTwo) 'excludeFromExport': true});

  final Circle circle;
  final Rect rect;
  final path1 = Path('M 100 100 L 300 100 L 200 300 z');
  final tria = Triangle();
  final polygon = Polygon([Point(10, 12), Point(20, 22)]);
  final polyline = Polyline([Point(10, 12), Point(20, 22)]);
  late final Group group = Group([FabricText('Text'), Line()]);
  final ellipse = Ellipse();
  final image = createImageStub();
  late final Group pathGroup = Group([
    Path('M 0 0 L 200 100 L 200 300 z'),
    Path('M 50 50 L 100 300 L 400 400 z'),
  ]);

  List<FabricObject> get objects => [
        circle,
        rect,
        path1,
        tria,
        polygon,
        polyline,
        group,
        ellipse,
        image,
        pathGroup,
      ];
}

String _svgDoc(String width, String height, String viewBox, String body,
        [String defs = '']) =>
    '<?xml version="1.0" encoding="UTF-8" standalone="no" ?>\n<!DOCTYPE svg PUBLIC "-//W3C//DTD SVG 1.1//EN" "http://www.w3.org/Graphics/SVG/1.1/DTD/svg11.dtd">\n<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" version="1.1" width="$width" height="$height" viewBox="$viewBox" xml:space="preserve">\n<desc>Created with Fabric.js $version</desc>\n<defs>\n$defs</defs>\n$body</svg>';

void main() {
  group('StaticCanvas', () {
    final canvas = _CountingCanvas(null, {
      'renderOnAddRemove': false,
      'enableRetinaScaling': false,
      'width': 200,
      'height': 200,
    });
    final canvas2 = _CountingCanvas(null, {
      'renderOnAddRemove': false,
      'enableRetinaScaling': false,
      'width': 200,
      'height': 200,
    });
    final lowerCanvasEl = canvas.lowerCanvasEl;

    setUp(() {
      canvas.clear();
      canvas.setDimensions({'width': 200, 'height': 200});
      canvas2.setDimensions({'width': 200, 'height': 200});
      canvas.backgroundColor = StaticCanvas.getDefaults()['backgroundColor'];
      canvas.backgroundImage =
          StaticCanvas.getDefaults()['backgroundImage'] as FabricObject?;
      canvas.overlayColor = StaticCanvas.getDefaults()['overlayColor'];
      canvas.viewportTransform = [1, 0, 0, 1, 0, 0];
      canvas.calcOffset();
      canvas.requestRenderAllOverride = null;
      canvas.cancelRequestedRender();
      canvas2.cancelRequestedRender();
      canvas.renderOnAddRemove = false;
      canvas2.renderOnAddRemove = false;
    });

    tearDown(() {
      canvas.cancelRequestedRender();
      canvas2.cancelRequestedRender();
      config.configure({'devicePixelRatio': 1});
    });

    for (final (name, options) in [
      ('{}', TDataUrlOptions<FabricObject>()),
      ('{ multiplier: 3 }', TDataUrlOptions<FabricObject>(multiplier: 3)),
    ]) {
      test('toBlob with options $name', () async {
        final canvas = StaticCanvas(null, {'width': 300, 'height': 300});
        final blob = await canvas.toBlob(options);
        expect(blob, isA<web.Blob>());
        expect(blob?.type, 'image/png');
      });
    }

    test('attempts webp format but may fallback to png in node environment',
        () {
      final canvas = StaticCanvas(null, {'width': 300, 'height': 300});
      final dataURL =
          canvas.toDataURL(TDataUrlOptions(format: 'webp', multiplier: 1));
      expect(dataURL, matches(RegExp(r'^data:image\/(webp|png)')));
    });

    test('prevents multiple canvas initialization', () {
      final canvas = StaticCanvas();
      expect(canvas.lowerCanvasEl, isNotNull);
      expect(() => StaticCanvas(canvas.lowerCanvasEl), throwsA(anything));
    });

    test('has correct initial properties', () {
      final canvas = StaticCanvas();
      expect(canvas.hasProperty('backgroundColor'), isTrue);
      expect(canvas.hasProperty('overlayColor'), isTrue);
      expect(canvas.hasProperty('includeDefaultValues'), isTrue);
      expect(canvas.hasProperty('renderOnAddRemove'), isTrue);
      expect(canvas.hasProperty('controlsAboveOverlay'), isTrue);
      expect(canvas.hasProperty('allowTouchScrolling'), isTrue);
      expect(canvas.hasProperty('imageSmoothingEnabled'), isTrue);
      expect(canvas.hasProperty('backgroundVpt'), isTrue);
      expect(canvas.hasProperty('overlayVpt'), isTrue);
      expect(canvas.$objects, isA<List>());
      expect(canvas.$objects.length, 0);

      expect(canvas.includeDefaultValues, true);
      expect(canvas.renderOnAddRemove, true);
      expect(canvas.controlsAboveOverlay, false);
      expect(canvas.allowTouchScrolling, false);
      expect(canvas.imageSmoothingEnabled, true);
      expect(canvas.backgroundVpt, true);
      expect(canvas.overlayVpt, true);

      expect(canvas.viewportTransform, isNot(same(canvas2.viewportTransform)));
    });

    test('provides getObjects method', () {
      expect(canvas.getObjects, isA<Function>());
      expect(canvas.getObjects(), isEmpty);
      expect(canvas.getObjects().length, 0);
    });

    test('provides getElement method', () {
      expect(canvas.getElement, isA<Function>());
      expect(canvas.getElement(), same(lowerCanvasEl));
    });

    test('provides item method to access objects by index', () {
      final rect = makeRect();
      expect(canvas.item, isA<Function>());
      canvas.add([rect]);
      expect(canvas.item(0), same(rect));
    });

    test('calculates offset correctly', () {
      expect(canvas.calcOffset, isA<Function>());
      final offset = canvas.calcOffset();
      expect({'left': offset.left, 'top': offset.top},
          equals({'left': 0, 'top': 0}));
    });

    test('adds objects to the canvas', () {
      final rect1 = makeRect();
      final rect2 = makeRect();
      final rect3 = makeRect();
      final rect4 = makeRect();
      var renderAllCount = 0;

      void countRenderAll() {
        renderAllCount++;
      }

      canvas.renderOnAddRemove = true;
      canvas.requestRenderAllOverride = countRenderAll;

      expect(canvas.add, isA<Function>());
      expect(canvas.add([rect1]), 1);
      expect(canvas.item(0), same(rect1));
      expect(renderAllCount, 1);

      expect(canvas.add([rect2, rect3, rect4]), 4);
      expect(canvas.getObjects().length, 4);
      expect(renderAllCount, 2);

      canvas.add([]);
      expect(renderAllCount, 2);

      expect(canvas.item(1), same(rect2));
      expect(canvas.item(2), same(rect3));
      expect(canvas.item(3), same(rect4));
    });

    test('handles objects that belong to a different canvas', () {
      final rect1 = makeRect();
      final control = <Map<String, Object?>>[];

      canvas.on('object:added', (opt) {
        control
            .add({'action': 'added', 'canvas': canvas, 'target': opt.target});
      });
      canvas.on('object:removed', (opt) {
        control
            .add({'action': 'removed', 'canvas': canvas, 'target': opt.target});
      });
      canvas2.on('object:added', (opt) {
        control
            .add({'action': 'added', 'canvas': canvas2, 'target': opt.target});
      });

      canvas.add([rect1]);
      expect(canvas.item(0), same(rect1));

      canvas2.add([rect1]);
      expect(canvas.item(0), isNull);
      expect(canvas.size(), 0);
      expect(canvas2.item(0), same(rect1));

      final expected = [
        {'action': 'added', 'target': rect1, 'canvas': canvas},
        {'action': 'removed', 'target': rect1, 'canvas': canvas},
        {'action': 'added', 'target': rect1, 'canvas': canvas2},
      ];
      expect(control, equals(expected));
    });

    test('respects renderOnAddRemove setting', () {
      final rect = makeRect();
      var renderAllCount = 0;
      canvas.renderOnAddRemove = false;
      canvas.requestRenderAllOverride = () => renderAllCount++;

      canvas.add([rect]);
      expect(renderAllCount, 0);
      expect(canvas.item(0), same(rect));

      canvas.add([makeRect(), makeRect(), makeRect()]);
      expect(canvas.getObjects().length, 4);
      expect(renderAllCount, 0);
    });

    test('fires object:added events', () {
      final objectsAdded = <Object?>[];
      canvas.on('object:added', (e) {
        objectsAdded.add(e.target);
      });

      final rect = Rect({'width': 10, 'height': 20});
      canvas.add([rect]);
      expect(objectsAdded[0], same(rect));

      final circle1 = Circle();
      final circle2 = Circle();
      canvas.add([circle1, circle2]);
      expect(objectsAdded[1], same(circle1));
      expect(objectsAdded[2], same(circle2));

      final circle3 = Circle();
      canvas.insertAt(2, [circle3]);
      expect(objectsAdded[3], same(circle3));
    });

    test('inserts objects at specified positions', () {
      final rect1 = makeRect();
      final rect2 = makeRect();
      var renderAllCount = 0;

      canvas.add([rect1, rect2]);
      expect(canvas.insertAt, isA<Function>());

      canvas.requestRenderAllOverride = () => renderAllCount++;
      canvas.renderOnAddRemove = true;
      expect(renderAllCount, 0);

      final rect = makeRect();
      canvas.insertAt(1, [rect]);
      expect(renderAllCount, 1);
      expect(canvas.item(1), same(rect));

      canvas.insertAt(2, [rect]);
      expect(renderAllCount, 2);
      expect(canvas.item(2), same(rect));

      canvas.insertAt(2, [rect]);
      expect(renderAllCount, 3);
    });

    test('respects renderOnAddRemove when inserting objects', () {
      final rect1 = makeRect();
      final rect2 = makeRect();
      var renderAllCount = 0;

      canvas.renderOnAddRemove = false;
      canvas.requestRenderAllOverride = () => renderAllCount++;

      canvas.add([rect1, rect2]);
      expect(renderAllCount, 0);

      final rect = makeRect();
      canvas.insertAt(1, [rect]);
      expect(renderAllCount, 0);
      expect(canvas.item(1), same(rect));

      canvas.insertAt(2, [rect]);
      expect(renderAllCount, 0);
    });

    test('removes objects correctly', () {
      final rect1 = makeRect();
      final rect2 = makeRect();
      final rect3 = makeRect();
      final rect4 = makeRect();
      var renderAllCount = 0;

      canvas.add([rect1, rect2, rect3, rect4]);
      canvas.requestRenderAllOverride = () => renderAllCount++;
      canvas.renderOnAddRemove = true;

      expect(canvas.remove, isA<Function>());
      expect(renderAllCount, 0);

      expect(canvas.remove([rect1])[0], same(rect1));
      expect(canvas.item(0), same(rect2));

      canvas.remove([rect2, rect3]);
      expect(renderAllCount, 2);
      expect(canvas.item(0), same(rect4));

      canvas.remove([rect4]);
      expect(renderAllCount, 3);
      expect(canvas.isEmpty(), true);
    });

    test('respects renderOnAddRemove when removing objects', () {
      final rect1 = makeRect();
      final rect2 = makeRect();
      var renderAllCount = 0;

      canvas.requestRenderAllOverride = () => renderAllCount++;
      canvas.renderOnAddRemove = false;

      canvas.add([rect1, rect2]);
      expect(renderAllCount, 0);
      expect(canvas.remove([rect1])[0], same(rect1));
      expect(renderAllCount, 0);
      expect(canvas.item(0), same(rect2));
    });

    test('fires object:removed events', () {
      final objectsRemoved = <Object?>[];
      canvas.on('object:removed', (e) {
        objectsRemoved.add(e.target);
      });

      final rect = Rect({'width': 10, 'height': 20});
      final circle1 = Circle();
      final circle2 = Circle();

      canvas.add([rect, circle1, circle2]);

      expect(canvas.item(0), same(rect));
      expect(canvas.item(1), same(circle1));
      expect(canvas.item(2), same(circle2));

      canvas.remove([rect]);
      expect(objectsRemoved[0], same(rect));
      expect(rect.canvas, isNull);

      canvas.remove([circle1, circle2]);
      expect(objectsRemoved[1], same(circle1));
      expect(circle1.canvas, isNull);
      expect(objectsRemoved[2], same(circle2));
      expect(circle2.canvas, isNull);

      expect(canvas.isEmpty(), true);
    });

    test('provides clearContext method', () {
      expect(canvas.clearContext, isA<Function>());
      canvas.clearContext(canvas.contextContainer!);
    });

    test('clears the canvas completely', () {
      expect(canvas.clear, isA<Function>());

      final bg = Rect({'width': 10, 'height': 20});
      canvas.backgroundColor = '#FF0000';
      canvas.overlayColor = '#FF0000';
      canvas.backgroundImage = bg;
      canvas.overlayImage = bg;

      final objectsRemoved = <Object?>[];
      canvas.on('object:removed', (e) {
        objectsRemoved.add(e.target);
      });

      final rect1 = makeRect();
      final rect2 = makeRect();
      final rect3 = makeRect();
      canvas.add([rect1, rect2, rect3]);

      canvas.clear();
      expect(canvas.getObjects().length, 0);
      expect(objectsRemoved[0], same(rect1));
      expect(objectsRemoved[1], same(rect2));
      expect(objectsRemoved[2], same(rect3));
      expect(canvas.backgroundColor, '');
      expect(canvas.overlayColor, '');
      expect(canvas.backgroundImage, isNull);
      expect(canvas.overlayImage, isNull);
    });

    test('provides renderAll method', () {
      expect(canvas.renderAll, isA<Function>());
      canvas.renderAll();
    });

    test('exports to canvas element of correct size', () {
      expect(canvas.toCanvasElement, isA<Function>());
      final canvasEl = canvas.toCanvasElement();
      expect(canvasEl.width, canvas.getWidth());
      expect(canvasEl.height, canvas.getHeight());
    });

    test('exports to canvas element with multiplier', () {
      expect(canvas.toCanvasElement, isA<Function>());
      const multiplier = 2.0;
      final canvasEl = canvas.toCanvasElement(multiplier);
      expect(canvasEl.width, canvas.getWidth() * multiplier);
      expect(canvasEl.height, canvas.getHeight() * multiplier);
    });

    test('generates data URL correctly', () {
      expect(canvas.toDataURL, isA<Function>());
      final rect = Rect({
        'width': 100,
        'height': 100,
        'fill': 'red',
        'top': 0,
        'left': 0,
      });
      canvas.add([rect]);
      final dataURL = canvas.toDataURL();
      // don't compare actual data url, as it is often browser-dependent
      expect(dataURL, isA<String>());
      expect(dataURL.substring(0, 21), 'data:image/png;base64');
      //we can just compare that the dataUrl generated differs from the dataURl of an empty canvas
      expect(dataURL.substring(200, 210) != 'AAAAAAAAAA', true);
    });

    test('supports retina scaling in data URL generation', () async {
      config.configure({'devicePixelRatio': 2});
      final c = StaticCanvas(null, {
        'enableRetinaScaling': true,
        'width': 10,
        'height': 10,
      });
      final dataUrl = c.toDataURL(TDataUrlOptions(enableRetinaScaling: true));
      c.cancelRequestedRender();
      final img = await _loadImg(dataUrl);
      expect(img.width, c.width * getDevicePixelRatio());
      expect(img.height, c.height * getDevicePixelRatio());
    });

    test('handles enableRetinaScaling: true with multiplier = 1', () async {
      config.configure({'devicePixelRatio': 2});
      final c = StaticCanvas(null, {
        'enableRetinaScaling': true,
        'width': 10,
        'height': 10,
      });
      final dataUrl = c
          .toDataURL(TDataUrlOptions(enableRetinaScaling: true, multiplier: 1));
      c.cancelRequestedRender();
      final img = await _loadImg(dataUrl);
      expect(img.width, c.width * getDevicePixelRatio());
      expect(img.height, c.height * getDevicePixelRatio());
    });

    test('handles enableRetinaScaling: true with multiplier = 3', () async {
      config.configure({'devicePixelRatio': 2});
      final c = StaticCanvas(null, {
        'enableRetinaScaling': true,
        'width': 10,
        'height': 10,
      });
      final dataUrl = c
          .toDataURL(TDataUrlOptions(enableRetinaScaling: true, multiplier: 3));
      c.cancelRequestedRender();
      final img = await _loadImg(dataUrl);
      expect(img.width, c.width * getDevicePixelRatio() * 3);
      expect(img.height, c.height * getDevicePixelRatio() * 3);
    });

    test('handles enableRetinaScaling: false with no multiplier', () async {
      config.configure({'devicePixelRatio': 2});
      final c = StaticCanvas(null, {
        'enableRetinaScaling': true,
        'width': 10,
        'height': 10,
      });
      final dataUrl = c.toDataURL(TDataUrlOptions(enableRetinaScaling: false));
      c.cancelRequestedRender();
      final img = await _loadImg(dataUrl);
      expect(img.width, c.width);
      expect(img.height, c.height);
    });

    test('handles enableRetinaScaling: false with multiplier = 1', () async {
      config.configure({'devicePixelRatio': 2});
      final c = StaticCanvas(null, {
        'enableRetinaScaling': true,
        'width': 10,
        'height': 10,
      });
      final dataUrl = c.toDataURL(
          TDataUrlOptions(enableRetinaScaling: false, multiplier: 1));
      c.cancelRequestedRender();
      final img = await _loadImg(dataUrl);
      expect(img.width, c.width);
      expect(img.height, c.height);
    });

    test('handles enableRetinaScaling: false with multiplier = 3', () async {
      config.configure({'devicePixelRatio': 2});
      final c = StaticCanvas(null, {
        'enableRetinaScaling': true,
        'width': 10,
        'height': 10,
      });
      final dataUrl = c.toDataURL(
          TDataUrlOptions(enableRetinaScaling: false, multiplier: 3));
      c.cancelRequestedRender();
      final img = await _loadImg(dataUrl);
      expect(img.width, c.width * 3);
      expect(img.height, c.height * 3);
    });

    test('generates JPEG data URL correctly', () {
      final dataURL = canvas.toDataURL(TDataUrlOptions(format: 'jpeg'));
      expect(dataURL.substring(0, 22), 'data:image/jpeg;base64');
    });

    test('supports cropping in data URL generation', () async {
      expect(canvas.toDataURL, isA<Function>());
      const croppingWidth = 75.0;
      const croppingHeight = 50.0;
      final dataURL = canvas.toDataURL(
          TDataUrlOptions(width: croppingWidth, height: croppingHeight));
      final img = await FabricImage.fromURL(dataURL);
      expect(img.width, croppingWidth);
      expect(img.height, croppingHeight);
    });

    test('centers objects horizontally', () {
      expect(canvas.centerObjectH, isA<Function>());
      final rect = makeRect({'left': 102, 'top': 202});
      canvas.add([rect]);
      canvas.centerObjectH(rect);
      expect(rect.getCenterPoint().x, canvas.width / 2);

      canvas.setZoom(4);
      expect(rect.getCenterPoint().x, canvas.height / 2);
      canvas.setZoom(1);
    });

    test('centers objects vertically', () {
      expect(canvas.centerObjectV, isA<Function>());
      final rect = makeRect({'left': 102, 'top': 202});
      canvas.add([rect]);
      canvas.centerObjectV(rect);
      expect(rect.getCenterPoint().y, canvas.height / 2);

      canvas.setZoom(2);
      expect(rect.getCenterPoint().y, canvas.height / 2);
    });

    test('centers objects both horizontally and vertically', () {
      expect(canvas.centerObject, isA<Function>());
      final rect = makeRect({'left': 102, 'top': 202});
      canvas.add([rect]);
      canvas.centerObject(rect);

      expect(rect.getCenterPoint().y, canvas.height / 2);
      expect(rect.getCenterPoint().x, canvas.height / 2);

      canvas.setZoom(4);
      expect(rect.getCenterPoint().y, canvas.height / 2);
      expect(rect.getCenterPoint().x, canvas.height / 2);
      canvas.setZoom(1);
    });

    test('centers objects horizontally in viewport', () {
      expect(canvas.viewportCenterObjectH, isA<Function>());
      final rect = makeRect({'left': 102, 'top': 202});
      const pan = 10.0;
      canvas.viewportTransform = [1, 0, 0, 1, 0, 0];
      canvas.add([rect]);

      final oldY = rect.top;
      canvas.viewportCenterObjectH(rect);
      expect(rect.getCenterPoint().x, canvas.width / 2);
      expect(rect.top, oldY);

      canvas.setZoom(2);
      canvas.viewportCenterObjectH(rect);
      expect(rect.getCenterPoint().x, canvas.width / (2 * canvas.getZoom()));
      expect(rect.top, oldY);

      canvas.absolutePan(Point(pan, pan));
      canvas.viewportCenterObjectH(rect);
      expect(
          rect.getCenterPoint().x, (canvas.width / 2 + pan) / canvas.getZoom());
      expect(rect.top, oldY);
    });

    test('centers objects vertically in viewport', () {
      expect(canvas.viewportCenterObjectV, isA<Function>());
      final rect = makeRect({'left': 102, 'top': 202});
      const pan = 10.0;
      canvas.viewportTransform = [1, 0, 0, 1, 0, 0];
      canvas.add([rect]);

      final oldX = rect.left;
      canvas.viewportCenterObjectV(rect);
      expect(rect.getCenterPoint().y, canvas.height / 2);
      expect(rect.left, oldX);

      canvas.setZoom(2);
      canvas.viewportCenterObjectV(rect);
      expect(rect.getCenterPoint().y, canvas.height / (2 * canvas.getZoom()));
      expect(rect.left, oldX);

      canvas.absolutePan(Point(pan, pan));
      canvas.viewportCenterObjectV(rect);
      expect(rect.getCenterPoint().y,
          (canvas.height / 2 + pan) / canvas.getZoom());
      expect(rect.left, oldX);
    });

    test('centers objects in viewport both horizontally and vertically', () {
      expect(canvas.viewportCenterObject, isA<Function>());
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
      expect(rect.getCenterPoint().y,
          (canvas.height / 2 + pan) / canvas.getZoom());
      expect(
          rect.getCenterPoint().x, (canvas.width / 2 + pan) / canvas.getZoom());
      canvas.viewportTransform = [1, 0, 0, 1, 0, 0];
    });

    test('generates SVG correctly', () {
      expect(canvas.toSVG, isA<Function>());
      canvas.clear();
      canvas.viewportTransform = [1, 0, 0, 1, 0, 0];
      final svg = canvas.toSVG();
      expect(svg, equalsSVG(CANVAS_SVG));
    });

    test('supports different encodings in SVG (ISO-8859-1)', () {
      expect(canvas.toSVG, isA<Function>());
      canvas.clear();
      canvas.viewportTransform = [1, 0, 0, 1, 0, 0];
      final svg = canvas.toSVG({'encoding': 'ISO-8859-1'});
      final svgDefaultEncoding = canvas.toSVG();
      expect(svg, isNot(svgDefaultEncoding));
      expect(
          svg,
          equalsSVG(CANVAS_SVG.replaceFirst(
              'encoding="UTF-8"', 'encoding="ISO-8859-1"')));
    });

    test('can generate SVG without preamble', () {
      expect(canvas.toSVG, isA<Function>());
      final withPreamble = canvas.toSVG();
      final withoutPreamble = canvas.toSVG({'suppressPreamble': true});
      expect(withPreamble, isNot(withoutPreamble));
      expect(withoutPreamble.substring(0, 4), '<svg');
    });

    test('generates SVG with viewBox', () {
      expect(canvas.toSVG, isA<Function>());
      canvas.clear();
      final svg = canvas.toSVG({
        'viewBox': {'x': 100, 'y': 100, 'width': 300, 'height': 300},
      });
      expect(svg, equalsSVG(CANVAS_SVG_VIEWBOX));
    });

    test('handles reviver function for all objects', () {
      expect(canvas.toSVG, isA<Function>());
      canvas.clear();
      final scene = _SvgScene();

      canvas.renderOnAddRemove = false;
      canvas.add(scene.objects);

      var reviverCount = 0;
      String reviver(String svg) {
        reviverCount++;
        return svg;
      }

      canvas.toSVG(null, reviver);
      expect(reviverCount, 14);

      canvas.renderOnAddRemove = true;
    });

    test('handles reviver function with background and overlay images', () {
      expect(canvas.toSVG, isA<Function>());
      canvas.clear();
      final scene = _SvgScene();
      final imageBG = createImageStub();
      final imageOL = createImageStub();

      canvas.renderOnAddRemove = false;
      canvas.add(scene.objects);
      canvas.backgroundImage = imageBG;
      canvas.overlayImage = imageOL;

      var reviverCount = 0;
      final len = canvas.size() + scene.group.size() + scene.pathGroup.size();

      String reviver(String svg) {
        reviverCount++;
        return svg;
      }

      canvas.toSVG(null, reviver);
      expect(reviverCount, len + 2);

      canvas.backgroundImage = null;
      canvas.overlayImage = null;
      canvas.renderOnAddRemove = true;
    });

    test('excludes objects marked with excludeFromExport from SVG', () {
      expect(canvas.toSVG, isA<Function>());
      canvas.clear();
      final scene = _SvgScene(excludeFirstTwo: true);

      canvas.renderOnAddRemove = false;
      canvas.add(scene.objects);

      var reviverCount = 0;
      final len = canvas.size() + scene.group.size() + scene.pathGroup.size();

      String reviver(String svg) {
        reviverCount++;
        return svg;
      }

      canvas.toSVG(null, reviver);
      expect(reviverCount, len - 2);

      canvas.renderOnAddRemove = true;
    });

    test('correctly includes clipPath in SVG output', () {
      final canvasClip = StaticCanvas(null, {
        'width': 400,
        'height': 400,
        'renderOnAddRemove': false,
      });
      canvasClip.clipPath = Rect({
        'left': 100.5,
        'top': 100.5,
        'width': 200,
        'height': 200,
      });
      canvasClip.add([
        Circle({'left': 200.5, 'top': 200.5, 'radius': 200})
      ]);

      final svg = canvasClip.toSVG();

      expect(
        sanitizeSVG(svg),
        '<?xml version="1.0" encoding="UTF-8" standalone="no" ?>\n'
        '<!DOCTYPE svg PUBLIC "-//W3C//DTD SVG 1.1//EN" "http://www.w3.org/Graphics/SVG/1.1/DTD/svg11.dtd">\n'
        '<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" version="1.1" width="400" height="400" viewBox="0 0 400 400" xml:space="preserve">\n'
        '<desc>Created with Fabric.js $version</desc>\n'
        '<defs>\n'
        '<clipPath id="SVGID" >\n'
        '\t<rect transform="matrix(1 0 0 1 100.5 100.5)" x="-100" y="-100" rx="0" ry="0" width="200" height="200" />\n'
        '</clipPath>\n'
        '</defs>\n'
        '<g clip-path="url(#SVGID)" >\n'
        '<g transform="matrix(1 0 0 1 200.5 200.5)"  >\n'
        '<circle style="stroke: none; stroke-width: 1; stroke-dasharray: none; stroke-linecap: butt; stroke-dashoffset: 0; stroke-linejoin: miter; stroke-miterlimit: 4; fill: rgb(0,0,0); fill-rule: nonzero; opacity: 1;"  cx="0" cy="0" r="200" />\n'
        '</g>\n'
        '</g>\n'
        '</svg>',
      );
    });

    test('handles excludeFromExport for background and overlay images', () {
      final imageBG = createImageStub();
      final imageOL = createImageStub();

      canvas.renderOnAddRemove = false;
      canvas.backgroundImage = imageBG;
      canvas.overlayImage = imageOL;

      const imageMarkup =
          '<g transform="matrix(1 0 0 1 0 0)"  >\n\t<image style="stroke: none; stroke-width: 0; stroke-dasharray: none; stroke-linecap: butt; stroke-dashoffset: 0; stroke-linejoin: miter; stroke-miterlimit: 4; fill: rgb(0,0,0); fill-rule: nonzero; opacity: 1;"  xlink:href="" x="0" y="0" width="0" height="0"></image>\n</g>\n';
      final expectedSVG =
          _svgDoc('200', '200', '0 0 200 200', imageMarkup + imageMarkup);

      final svg1 = canvas.toSVG();
      expect(svg1, equalsSVG(expectedSVG));

      imageBG.excludeFromExport = true;
      imageOL.excludeFromExport = true;

      final expectedSVG2 = _svgDoc('200', '200', '0 0 200 200', '');
      final svg2 = canvas.toSVG();
      expect(svg2, equalsSVG(expectedSVG2));

      canvas.backgroundImage = null;
      canvas.overlayImage = null;
      canvas.renderOnAddRemove = true;
    });

    test('converts canvas to JSON correctly', () {
      expect(canvas.toJSON, isA<Function>());
      expect(
          jsonEncode(canvas), jsonEncode({'version': version, 'objects': []}));

      canvas.backgroundColor = '#ff5555';
      canvas.overlayColor = 'rgba(0,0,0,0.2)';
      expect(
          _json(canvas.toJSON()),
          equals({
            'version': version,
            'objects': [],
            'background': '#ff5555',
            'overlay': 'rgba(0,0,0,0.2)',
          }));

      canvas.add([makeRect()]);
      expect(_json(canvas.toJSON()), equals(_json(RECT_JSON)));
    });

    test('handles custom properties in toObject correctly', () {
      final rect = Rect({'width': 10, 'height': 20});
      rect.padding = 123;
      canvas.add([rect]);
      rect.set('foo', 'bar');

      canvas.set('bar', 456);

      final data = canvas.toObject(['padding', 'foo', 'bar', 'baz']);
      final obj0 = (data['objects'] as List)[0] as Map;
      expect(obj0.containsKey('padding'), isTrue);
      expect(obj0.containsKey('foo'), isTrue);
      expect(obj0.containsKey('bar'), isFalse);
      expect(obj0.containsKey('baz'), isFalse);
      expect(data.containsKey('foo'), isFalse);
      expect(data.containsKey('baz'), isFalse);
      expect(data.containsKey('bar'), isTrue);
    });

    test('serializes backgroundImage to JSON correctly', () async {
      canvas.backgroundImage = await createImageObject();

      final json = canvas.toJSON();

      fixImageDimension(json['backgroundImage'] as Map<String, dynamic>);
      expect(_json(json['backgroundImage']),
          sameImageObject(REFERENCE_IMG_OBJECT));

      canvas.backgroundImage = null;
    });

    test('includes custom props for backgroundImage when specified', () async {
      final image = await createImageObject();
      canvas.backgroundImage = image;
      image.set('custom', 'yes');

      final json = canvas.toObject(['custom']);

      expect((json['backgroundImage'] as Map)['custom'], 'yes');

      canvas.backgroundImage = null;
    });

    test('serializes overlayImage to JSON correctly', () async {
      canvas.overlayImage = await createImageObject();

      final json = canvas.toJSON();

      fixImageDimension(json['overlayImage'] as Map<String, dynamic>);
      expect(
          _json(json['overlayImage']), sameImageObject(REFERENCE_IMG_OBJECT));

      canvas.overlayImage = null;
    });

    test('includes custom props for overlayImage when specified', () async {
      final image = await createImageObject();
      canvas.overlayImage = image;
      image.set('custom', 'yes');

      final json = canvas.toObject(['custom']);

      expect((json['overlayImage'] as Map)['custom'], 'yes');

      canvas.overlayImage = null;
    });

    test('generates dataless JSON correctly', () {
      final path = Path('M 100 100 L 300 100 L 200 300 z', {
        'sourcePath': 'http://example.com/',
      });
      canvas.add([path]);

      expect(_json(canvas.toDatalessJSON()), equals(_json(PATH_DATALESS_JSON)));
    });

    test('serializes to object correctly', () {
      expect(canvas.toObject, isA<Function>());

      final expectedObject = {
        'version': version,
        'objects': canvas.getObjects(),
      };

      expect(_json(canvas.toObject()), equals(_json(expectedObject)));

      final rect = makeRect();
      canvas.add([rect]);

      expect(((canvas.toObject()['objects'] as List)[0] as Map)['type'],
          rect.constructorType);
    });

    test('respects includeDefaultValues setting', () {
      canvas.includeDefaultValues = false;
      final rect = makeRect();
      canvas.add([rect]);

      final cObject = canvas.toObject();
      final expectedRect = {
        'version': version,
        'type': 'Rect',
        'width': 10,
        'height': 10,
        'top': 0,
        'left': 0,
      };

      expect(_json((cObject['objects'] as List)[0]), equals(expectedRect));

      canvas.includeDefaultValues = true;
    });

    test('respects excludeFromExport setting', () {
      final rect = makeRect();
      final rect2 = makeRect();
      final rect3 = makeRect();
      final clipPath = makeRect();

      canvas.clear();
      canvas.add([rect, rect2, rect3]);
      canvas.clipPath = clipPath;

      var canvasObj = canvas.toObject();
      expect((canvasObj['objects'] as List).length, 3);
      expect(_json(canvasObj['clipPath']), equals(_json(clipPath.toObject())));

      rect.excludeFromExport = true;
      rect2.excludeFromExport = true;
      clipPath.excludeFromExport = true;

      canvasObj = canvas.toObject();
      expect((canvasObj['objects'] as List).length, 1);
      expect(canvasObj['clipPath'], isNull);
    });

    test('respects excludeFromExport for background and overlay elements', () {
      final rect = makeRect();
      final rect2 = makeRect();
      final rect3 = makeRect();
      final bgColor = Gradient({
        'type': 'linear',
        'colorStops': [
          {'offset': 0, 'color': 'black'},
          {'offset': 1, 'color': 'white'},
        ],
        'coords': {'x1': 0, 'x2': 300, 'y1': 0, 'y2': 0},
      });

      canvas.clear();
      canvas.backgroundImage = rect;
      canvas.overlayImage = rect2;
      canvas.backgroundColor = bgColor;
      canvas.overlayColor = 'red';
      canvas.add([rect3]);

      final rectToObject = rect.toObject();
      final rect2ToObject = rect2.toObject();
      final bgc2ToObject = bgColor.toObject();
      var canvasToObject = canvas.toObject();

      expect(_json(canvasToObject['backgroundImage']),
          equals(_json(rectToObject)));
      expect(
          _json(canvasToObject['overlayImage']), equals(_json(rect2ToObject)));
      expect(_json(canvasToObject['background']), equals(_json(bgc2ToObject)));
      expect(canvasToObject['overlay'], 'red');

      rect.excludeFromExport = true;
      rect2.excludeFromExport = true;
      bgColor.excludeFromExport = true;

      canvasToObject = canvas.toObject();
      expect(canvasToObject['backgroundImage'], isNull);
      expect(canvasToObject['overlayImage'], isNull);
      expect(canvasToObject['background'], isNull);
    });

    test('generates dataless object representation', () {
      expect(canvas.toDatalessObject, isA<Function>());

      final expectedObject = {
        'version': version,
        'objects': canvas.getObjects(),
      };

      expect(_json(canvas.toDatalessObject()), equals(_json(expectedObject)));

      final rect = makeRect();
      canvas.add([rect]);

      expect(((canvas.toObject()['objects'] as List)[0] as Map)['type'],
          rect.constructorType);
    });

    test(
        'includes additional properties in object representation when specified',
        () {
      canvas.set('freeDrawingColor', 'red');
      canvas.set('foobar', 123);

      final expectedObject = {
        'version': version,
        'objects': canvas.getObjects(),
        'freeDrawingColor': 'red',
        'foobar': 123,
      };

      expect(_json(canvas.toObject(['freeDrawingColor', 'foobar'])),
          equals(_json(expectedObject)));

      final rect = makeRect();
      rect.set('foobar', 456);
      canvas.add([rect]);

      expect(
          ((canvas.toObject(['smthelse'])['objects'] as List)[0] as Map)
              .containsKey('foobar'),
          isFalse);
      expect(
          ((canvas.toObject(['foobar'])['objects'] as List)[0] as Map)
              .containsKey('foobar'),
          isTrue);
    });

    test('correctly reports if canvas is empty', () {
      expect(canvas.isEmpty, isA<Function>());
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
      expect(canvas.renderOnAddRemove, true);
    });

    test('restores renderOnAddRemove when loadFromJSON is aborted', () async {
      canvas.renderOnAddRemove = true;
      final abortController = web.AbortController();
      final promise = canvas
          .loadFromJSON(PATH_JSON, null, {'signal': abortController.signal});
      abortController.abort();
      await expectLater(promise, throwsA(anything));
      expect(canvas.renderOnAddRemove, true);
    });

    void expectLoadedPath(FabricObject obj) {
      expect(obj.get('left'), 268);
      expect(obj.get('top'), 266);
      expect(obj.get('width'), 49.803999999999995);
      expect(obj.get('height'), 48.027);
      expect(obj.get('fill'), 'rgb(0,0,0)');
      expect(obj.get('stroke'), isNull);
      expect(obj.get('strokeWidth'), 1);
      expect(obj.get('scaleX'), 1);
      expect(obj.get('scaleY'), 1);
      expect(obj.get('angle'), 0);
      expect(obj.get('flipX'), false);
      expect(obj.get('flipY'), false);
      expect(obj.get('opacity'), 1);
      expect((obj.get('path') as List).length, greaterThan(0));
    }

    test('loads from JSON string correctly', () async {
      expect(canvas.loadFromJSON, isA<Function>());

      await canvas.loadFromJSON(PATH_JSON);
      expect(canvas.hasProperty('objects'), isFalse);
      final obj = canvas.item(0)!;

      expect(canvas.isEmpty(), isFalse);
      expect(obj.constructorType, 'Path');
      expect(canvas.backgroundColor, '#ff5555');
      expectLoadedPath(obj);
    });

    test('loads from JSON object correctly', () async {
      expect(canvas.loadFromJSON, isA<Function>());

      await canvas.loadFromJSON(PATH_JSON);
      final obj = canvas.item(0)!;

      expect(canvas.isEmpty(), isFalse);
      expect(obj.constructorType, 'Path');
      expect(canvas.backgroundColor, '#ff5555');
      expect(canvas.overlayColor, 'rgba(0,0,0,0.2)');
      expectLoadedPath(obj);
    });

    test('loads from JSON object without defaults correctly', () async {
      expect(canvas.loadFromJSON, isA<Function>());

      await canvas.loadFromJSON(PATH_WITHOUT_DEFAULTS_JSON);
      final obj = canvas.item(0)!;

      expect(canvas.isEmpty(), isFalse);
      expect(obj.constructorType, 'Path');
      expect(canvas.backgroundColor, '#ff5555');
      expect(canvas.overlayColor, 'rgba(0,0,0,0.2)');
      expectLoadedPath(obj);
    });

    test('loads JSON with image background correctly', () async {
      final serialized = _imageBackgroundJSON();

      await canvas.loadFromJSON(serialized);

      expect(canvas.isEmpty(), isFalse);
      expect(canvas.backgroundColor, 'green');
      expect(canvas.backgroundImage, isA<FabricImage>());
    });

    test('handles AbortController signal when loading JSON', () async {
      final serialized = _imageBackgroundJSON();
      final abortController = web.AbortController();

      try {
        final promise = canvas
            .loadFromJSON(serialized, null, {'signal': abortController.signal});
        abortController.abort();
        await promise;
        // Should not reach here
        expect(true, false);
      } catch (err) {
        expect(err, isA<JSObject>());
        expect((err as web.Event).type, 'abort');
      }
    });

    test('validates external resources before loading JSON', () async {
      final blockedUrl = IMG_SRC;
      final image = {...REFERENCE_IMG_OBJECT, 'src': blockedUrl};
      final group = Group([]).toObject();
      final rect = Rect({'width': 10, 'height': 10}).toObject();
      final resourceValidator = _ValidatorMock(false);

      await canvas.loadFromJSON(
        {
          'objects': [
            {
              ...group,
              'objects': [image]
            },
            {
              ...rect,
              'fill': {'type': 'pattern', 'source': blockedUrl},
            },
          ],
          'backgroundImage': image,
        },
        null,
        {'resourceValidator': resourceValidator.call},
      );

      expect(resourceValidator.calls.length, 3);
      expect(resourceValidator.calls, contains(blockedUrl));
      expect(canvas.getObjects(), hasLength(2));
      expect(canvas.item(0), isA<Group>());
      expect((canvas.item(0) as Group).getObjects(), hasLength(0));
      expect(canvas.item(1), isA<Rect>());
      expect((canvas.item(1) as Rect).fill, isNull);
      expect(canvas.backgroundImage, isNull);
    });

    test('loads resources accepted by an async resource validator', () async {
      final image = {...REFERENCE_IMG_OBJECT, 'src': IMG_SRC};
      final resourceValidator = _ValidatorMock(true);

      await canvas.loadFromJSON(
          {
            'objects': [image]
          },
          null,
          {
            'resourceValidator': resourceValidator.call,
          });

      expect(resourceValidator.calls, contains(IMG_SRC));
      expect(canvas.item(0), isA<FabricImage>());
    });

    test('validates every resource in a deeply nested JSON payload', () async {
      const badUrl = 'http://www.badlink.com';
      Map<String, dynamic> image() => {...REFERENCE_IMG_OBJECT, 'src': badUrl};
      Map<String, dynamic> pattern() => {'type': 'pattern', 'source': badUrl};
      Map<String, dynamic> rect() => {
            ...Rect({'width': 10, 'height': 10}).toObject(),
            'fill': pattern(),
            'stroke': pattern(),
          };
      Map<String, dynamic> group(List<Map<String, dynamic>> objects) => {
            ...Group([]).toObject(),
            'objects': objects,
          };
      final resourceValidator = _ValidatorMock(false);

      await canvas.loadFromJSON(
        {
          'backgroundImage': image(),
          'overlayImage': image(),
          'objects': [
            rect(),
            group([
              image(),
              group([
                rect(),
                {
                  ...image(),
                  'fill': pattern(),
                  'stroke': pattern(),
                },
              ]),
            ]),
          ],
        },
        null,
        {'resourceValidator': resourceValidator.call},
      );

      expect(resourceValidator.calls.length, 10);
      expect(resourceValidator.calls, contains(badUrl));
      expect(resourceValidator.calls, equals(List.filled(10, badUrl)));
    });

    test('preserves custom properties when loading from JSON', () async {
      final rect = Rect({'width': 10, 'height': 20});
      rect.padding = 123;
      rect.set('foo', 'bar');

      canvas.add([rect]);

      final jsonWithoutFoo = canvas.toObject(['padding']);
      final jsonWithFoo = canvas.toObject(['padding', 'foo']);

      expect(_json(jsonWithFoo), equals(_json(RECT_JSON_WITH_PADDING)));
      expect(
          _json(jsonWithoutFoo), isNot(equals(_json(RECT_JSON_WITH_PADDING))));

      canvas.clear();
      await canvas.loadFromJSON(jsonWithFoo);

      final obj = canvas.item(0)!;

      expect(obj.padding, 123);
      expect(obj.get('foo'), 'bar');
    });

    test('loads text objects correctly from JSON', () async {
      const json =
          '{"objects":[{"type":"Text","left":150,"top":200,"width":128,"height":64.32,"fill":"#000000","stroke":"","strokeWidth":"","scaleX":0.8,"scaleY":0.8,"angle":0,"flipX":false,"flipY":false,"opacity":1,"text":"NAME HERE","fontSize":24,"fontWeight":"normal","fontFamily":"Delicious_500","fontStyle":"normal","lineHeight":"","textDecoration":"","textAlign":"center","path":"","strokeStyle":"","backgroundColor":""}],"background":"#ffffff"}';

      await canvas.loadFromJSON(json);
      canvas.renderAll();

      expect(canvas.item(0)!.constructorType, 'Text');
      expect(canvas.item(0)!.left, 150);
      expect(canvas.item(0)!.top, 200);
      expect(canvas.item(0)!.get('text'), 'NAME HERE');
    });

    test('loads clipPath correctly from JSON', () async {
      final canvas3 = StaticCanvas();
      const json =
          '{"clipPath": {"type":"Text","left":150,"top":200,"width":128,"height":64.32,"fill":"#000000","stroke":"","strokeWidth":"","scaleX":0.8,"scaleY":0.8,"angle":0,"flipX":false,"flipY":false,"opacity":1,"text":"NAME HERE","fontSize":24,"fontWeight":"normal","fontFamily":"Delicious_500","fontStyle":"normal","lineHeight":"","textDecoration":"","textAlign":"center","path":"","strokeStyle":"","backgroundColor":""}}';

      await canvas3.loadFromJSON(json);

      expect(canvas3.clipPath, isA<FabricText>());
      expect(canvas3.clipPath!.constructorType, 'Text');
    });

    test('sends objects to the back of the stack', () {
      expect(canvas.sendObjectToBack, isA<Function>());
      final rect1 = makeRect();
      final rect2 = makeRect();
      final rect3 = makeRect();

      canvas.add([rect1, rect2, rect3]);

      canvas.sendObjectToBack(rect3);
      expect(canvas.item(0), same(rect3));

      canvas.sendObjectToBack(rect2);
      expect(canvas.item(0), same(rect2));

      canvas.sendObjectToBack(rect2);
      expect(canvas.item(0), same(rect2));
    });

    test('brings objects to the front of the stack', () {
      expect(canvas.bringObjectToFront, isA<Function>());
      final rect1 = makeRect();
      final rect2 = makeRect();
      final rect3 = makeRect();

      canvas.add([rect1, rect2, rect3]);

      canvas.bringObjectToFront(rect1);
      expect(canvas.item(2), same(rect1));

      canvas.bringObjectToFront(rect2);
      expect(canvas.item(2), same(rect2));

      canvas.bringObjectToFront(rect2);
      expect(canvas.item(2), same(rect2));
    });

    test('sends objects backwards in the stack', () {
      expect(canvas.sendObjectBackwards, isA<Function>());
      final rect1 = makeRect();
      final rect2 = makeRect();
      final rect3 = makeRect();

      canvas.add([rect1, rect2, rect3]);

      // [ 1, 2, 3 ]
      expect(canvas.item(0), same(rect1));
      expect(canvas.item(1), same(rect2));
      expect(canvas.item(2), same(rect3));

      canvas.sendObjectBackwards(rect3);

      // moved 3 one level back — [1, 3, 2]
      expect(canvas.item(0), same(rect1));
      expect(canvas.item(2), same(rect2));
      expect(canvas.item(1), same(rect3));

      canvas.sendObjectBackwards(rect3);

      // moved 3 one level back — [3, 1, 2]
      expect(canvas.item(1), same(rect1));
      expect(canvas.item(2), same(rect2));
      expect(canvas.item(0), same(rect3));

      canvas.sendObjectBackwards(rect3);

      // 3 stays at the deepEqual position — [2, 3, 1]
      expect(canvas.item(1), same(rect1));
      expect(canvas.item(2), same(rect2));
      expect(canvas.item(0), same(rect3));

      canvas.sendObjectBackwards(rect2);

      expect(canvas.item(2), same(rect1));
      expect(canvas.item(1), same(rect2));
      expect(canvas.item(0), same(rect3));

      canvas.sendObjectBackwards(rect2);

      expect(canvas.item(2), same(rect1));
      expect(canvas.item(0), same(rect2));
      expect(canvas.item(1), same(rect3));

      canvas.sendObjectBackwards(rect1, true);

      expect(canvas.item(1), same(rect1));
      expect(canvas.item(0), same(rect2));
      expect(canvas.item(2), same(rect3));

      rect1.set({'top': 100});
      rect1.setCoords();
      canvas.sendObjectBackwards(rect1, true);

      expect(canvas.item(1), same(rect1));
      expect(canvas.item(0), same(rect2));
      expect(canvas.item(2), same(rect3));
    });

    test('brings objects forward in the stack', () {
      expect(canvas.bringObjectForward, isA<Function>());
      final rect1 = makeRect();
      final rect2 = makeRect();
      final rect3 = makeRect();

      canvas.add([rect1, rect2, rect3]);

      // initial position — [ 1, 2, 3 ]
      expect(canvas.item(0), same(rect1));
      expect(canvas.item(1), same(rect2));
      expect(canvas.item(2), same(rect3));

      canvas.bringObjectForward(rect1);

      // 1 moves one way up — [ 2, 1, 3 ]
      expect(canvas.item(1), same(rect1));
      expect(canvas.item(0), same(rect2));
      expect(canvas.item(2), same(rect3));

      canvas.bringObjectForward(rect1);

      // 1 moves one way up again — [ 2, 3, 1 ]
      expect(canvas.item(2), same(rect1));
      expect(canvas.item(0), same(rect2));
      expect(canvas.item(1), same(rect3));

      canvas.bringObjectForward(rect1);

      // 1 is already all the way on top and so doesn't change position — [ 2, 3, 1 ]
      expect(canvas.item(2), same(rect1));
      expect(canvas.item(0), same(rect2));
      expect(canvas.item(1), same(rect3));

      canvas.bringObjectForward(rect3);

      // 1 is already all the way on top and so doesn't change position — [ 2, 1, 3 ]
      expect(canvas.item(1), same(rect1));
      expect(canvas.item(0), same(rect2));
      expect(canvas.item(2), same(rect3));

      canvas.bringObjectForward(rect2, true);
      // [ 1, 2, 3 ]
      expect(canvas.item(0), same(rect1));
      expect(canvas.item(1), same(rect2));
      expect(canvas.item(2), same(rect3));

      rect2.set({'left': 200});
      rect2.setCoords();
      canvas.bringObjectForward(rect2, true);

      // rect2, rect3 do not overlap
      expect(canvas.item(0), same(rect1));
      expect(canvas.item(1), same(rect2));
      expect(canvas.item(2), same(rect3));
    });

    test('moves objects to specific positions in the stack', () {
      expect(canvas.moveObjectTo, isA<Function>());
      final rect1 = makeRect();
      final rect2 = makeRect();
      final rect3 = makeRect();

      canvas.add([rect1, rect2, rect3]);

      // [ 1, 2, 3 ]
      expect(canvas.item(0), same(rect1));
      expect(canvas.item(1), same(rect2));
      expect(canvas.item(2), same(rect3));

      canvas.moveObjectTo(rect3, 0);

      // moved 3 to level 0 — [3, 1, 2]
      expect(canvas.item(1), same(rect1));
      expect(canvas.item(2), same(rect2));
      expect(canvas.item(0), same(rect3));

      canvas.moveObjectTo(rect3, 1);

      // moved 3 to level 1 — [1, 3, 2]
      expect(canvas.item(0), same(rect1));
      expect(canvas.item(2), same(rect2));
      expect(canvas.item(1), same(rect3));

      canvas.moveObjectTo(rect3, 2);

      // moved 3 to level 2 — [1, 2, 3]
      expect(canvas.item(0), same(rect1));
      expect(canvas.item(1), same(rect2));
      expect(canvas.item(2), same(rect3));

      canvas.moveObjectTo(rect3, 2);

      // moved 3 to same level 2 and so doesn't change position — [1, 2, 3]
      expect(canvas.item(0), same(rect1));
      expect(canvas.item(1), same(rect2));
      expect(canvas.item(2), same(rect3));

      canvas.moveObjectTo(rect2, 0);

      // moved 2 to level 0 — [2, 1, 3]
      expect(canvas.item(1), same(rect1));
      expect(canvas.item(0), same(rect2));
      expect(canvas.item(2), same(rect3));

      canvas.moveObjectTo(rect2, 2);

      // moved 2 to level 2 — [1, 3, 2]
      expect(canvas.item(0), same(rect1));
      expect(canvas.item(2), same(rect2));
      expect(canvas.item(1), same(rect3));
    });

    test('accesses items by index', () {
      expect(canvas.item, isA<Function>());
      final rect1 = makeRect();
      final rect2 = makeRect();

      canvas.add([rect1, rect2]);

      expect(canvas.item(0), same(rect1));
      expect(canvas.item(1), same(rect2));

      canvas.remove([canvas.item(0)!]);

      expect(canvas.item(0), same(rect2));
    });

    test('calculates complexity correctly', () {
      expect(canvas.complexity, isA<Function>());
      expect(canvas.complexity(), 0);

      canvas.add([makeRect()]);
      expect(canvas.complexity(), 1);

      canvas.add([makeRect(), makeRect()]);
      expect(canvas.complexity(), 3);
    });

    test('provides string representation', () {
      expect(canvas.toString, isA<Function>());
      expect(canvas.toString(), '#<Canvas (0): { objects: 0 }>');

      canvas.add([makeRect()]);
      expect(canvas.toString(), '#<Canvas (1): { objects: 1 }>');
    });

    test('clones canvas with all objects', () async {
      final canvas2 = StaticCanvas(null, {
        'renderOnAddRemove': false,
        'width': 10,
        'height': 10,
      });
      expect(canvas.clone, isA<Function>());

      final rect = Rect();
      canvas2.add([rect]);

      final cloned = await canvas2.clone([]);

      expect(cloned, isA<StaticCanvas>());
      // check regression
      expect(cloned is Canvas, isFalse);

      final clonedRect = cloned.getObjects()[0];
      expect(clonedRect.constructorType, 'Rect');
      expect(clonedRect.width, rect.width);
      expect(cloned.width, canvas2.width);
    });

    test('clones canvas without data', () {
      final canvas2 = StaticCanvas(null, {
        'renderOnAddRemove': false,
        'width': 10,
        'height': 10,
      });
      expect(canvas.clone, isA<Function>());

      final rect = Rect();
      canvas2.add([rect]);
      canvas2.backgroundColor = 'red';

      final cloned = canvas2.cloneWithoutData();

      expect(cloned, isA<StaticCanvas>());

      final clonedObjects = cloned.getObjects();
      expect(clonedObjects.length, 0);
      expect(cloned.width, canvas2.width);
      expect(cloned.backgroundColor, isNot('red'));
    });

    test('gets and sets width', () {
      expect(canvas.getWidth, isA<Function>());
      expect(canvas.getWidth(), 200);

      canvas.setDimensions({'width': 444});
      expect(canvas.getWidth(), 444);
      expect(canvas.lowerCanvasEl!.style.width, '444px');
    });

    test('gets and sets height', () {
      expect(canvas.getHeight, isA<Function>());
      expect(canvas.getHeight(), 200);

      canvas.setDimensions({'height': 765});
      expect(canvas.getHeight(), 765);
      expect(canvas.lowerCanvasEl!.style.height, '765px');
    });

    test('supports css-only width setting', () {
      canvas.setDimensions({'width': 123});
      canvas.setDimensions({'width': '100%'}, {'cssOnly': true});

      expect(canvas.lowerCanvasEl!.style.width, '100%');
      expect(canvas.getWidth(), 123);
    });

    test('supports css-only height setting', () {
      canvas.setDimensions({'height': 123});
      canvas.setDimensions({'height': '100%'}, {'cssOnly': true});

      expect(canvas.lowerCanvasEl!.style.height, '100%');
      expect(canvas.getHeight(), 123);
    });

    test('supports css-only dimension setting', () {
      canvas.setDimensions({'width': 200, 'height': 200});
      canvas.setDimensions(
          {'width': '250px', 'height': '350px'}, {'cssOnly': true});

      expect(canvas.lowerCanvasEl!.style.width, '250px');
      expect(canvas.lowerCanvasEl!.style.height, '350px');
      expect(canvas.getWidth(), 200);
      expect(canvas.getHeight(), 200);
    });

    test('supports backstore-only width setting', () {
      canvas.setDimensions({'width': 123});
      canvas.setDimensions({'width': 500}, {'backstoreOnly': true});

      expect(canvas.lowerCanvasEl!.style.width, '123px');
      expect(canvas.getWidth(), 500);
    });

    test('supports backstore-only height setting', () {
      canvas.setDimensions({'height': 123});
      canvas.setDimensions({'height': 500}, {'backstoreOnly': true});

      expect(canvas.lowerCanvasEl!.style.height, '123px');
      expect(canvas.getHeight(), 500);
    });

    test('supports backstore-only dimension setting', () {
      canvas.setDimensions({'width': 200, 'height': 200});
      canvas.setDimensions(
          {'width': 250, 'height': 350}, {'backstoreOnly': true});

      expect(canvas.lowerCanvasEl!.style.width, '200px');
      expect(canvas.lowerCanvasEl!.style.height, '200px');
      expect(canvas.getWidth(), 250);
      expect(canvas.getHeight(), 350);

      canvas.cancelRequestedRender();
    });

    test('removes objects with animation', () {},
        skip: 'it.skip in the TS spec (fxRemove no longer exists)');

    test('sets viewport transform correctly', () {
      expect(canvas.setViewportTransform, isA<Function>());

      final vpt = <double>[2, 0, 0, 2, 50, 50];
      canvas.viewportTransform = toVpt(StaticCanvas.getDefaults());

      expect(canvas.viewportTransform, equals([1, 0, 0, 1, 0, 0]));

      canvas.setViewportTransform(vpt);
      expect(canvas.viewportTransform, equals(vpt));

      canvas.viewportTransform = toVpt(StaticCanvas.getDefaults());
    });

    test('gets zoom level correctly', () {
      expect(canvas.getZoom, isA<Function>());

      final vpt = <double>[2, 0, 0, 2, 50, 50];
      canvas.viewportTransform = toVpt(StaticCanvas.getDefaults());

      expect(canvas.getZoom(), 1);

      canvas.setViewportTransform(vpt);
      expect(canvas.getZoom(), 2);

      canvas.viewportTransform = toVpt(StaticCanvas.getDefaults());
    });

    test('returns the scale magnitude when viewport transform encodes rotation',
        () {
      const cos = math.sqrt1_2, sin = math.sqrt1_2;
      canvas.setViewportTransform([cos, sin, -sin, cos, 0, 0]);
      expect(canvas.getZoom(), closeTo(1, 0.005));

      canvas.setViewportTransform([2 * cos, 2 * sin, -2 * sin, 2 * cos, 0, 0]);
      expect(canvas.getZoom(), closeTo(2, 0.005));

      canvas.viewportTransform = toVpt(StaticCanvas.getDefaults());
    });

    test('sets zoom level correctly', () {
      expect(canvas.setZoom, isA<Function>());
      expect(canvas.getZoom(), 1);

      canvas.setZoom(2);
      expect(canvas.getZoom(), 2);

      canvas.viewportTransform = toVpt(StaticCanvas.getDefaults());
    });

    test('zooms to specific point correctly', () {
      expect(canvas.zoomToPoint, isA<Function>());
      expect(canvas.viewportTransform, equals([1, 0, 0, 1, 0, 0]));

      final point = Point(50, 50);

      canvas.zoomToPoint(point, 1);
      expect(canvas.viewportTransform, equals([1, 0, 0, 1, 0, 0]));

      canvas.zoomToPoint(point, 2);
      expect(canvas.viewportTransform, equals([2, 0, 0, 2, -50, -50]));

      canvas.zoomToPoint(point, 3);
      expect(canvas.viewportTransform, equals([3, 0, 0, 3, -100, -100]));

      canvas.viewportTransform = toVpt(StaticCanvas.getDefaults());
    });

    test('applies absolute panning correctly', () {
      expect(canvas.absolutePan, isA<Function>());
      expect(canvas.viewportTransform, equals([1, 0, 0, 1, 0, 0]));

      final point = Point(50, 50);

      canvas.absolutePan(point);
      expect(
          canvas.viewportTransform, equals([1, 0, 0, 1, -point.x, -point.y]));

      canvas.absolutePan(point);
      expect(
          canvas.viewportTransform, equals([1, 0, 0, 1, -point.x, -point.y]));

      canvas.viewportTransform = toVpt(StaticCanvas.getDefaults());
    });

    test('applies relative panning correctly', () {
      expect(canvas.relativePan, isA<Function>());
      expect(canvas.viewportTransform, equals([1, 0, 0, 1, 0, 0]));

      final point = Point(-50, -50);

      canvas.relativePan(point);
      expect(canvas.viewportTransform, equals([1, 0, 0, 1, -50, -50]));

      canvas.relativePan(point);
      expect(canvas.viewportTransform, equals([1, 0, 0, 1, -100, -100]));

      canvas.viewportTransform = toVpt(StaticCanvas.getDefaults());
    });

    test('gets canvas context correctly', () {
      expect(canvas.getContext, isA<Function>());
      final context = canvas.getContext();
      expect(context, same(canvas.contextContainer));
    });

    test('calculates viewport boundaries correctly', () {
      expect(canvas.calcViewportBoundaries, isA<Function>());
      canvas.calcViewportBoundaries();

      _expectPoint(canvas.vptCoords.tl, 0, 0);
      _expectPoint(canvas.vptCoords.tr, canvas.getWidth(), 0);
      _expectPoint(canvas.vptCoords.bl, 0, canvas.getHeight());
      _expectPoint(canvas.vptCoords.br, canvas.getWidth(), canvas.getHeight());
    });

    test('calculates viewport boundaries correctly with zoom', () {
      expect(canvas.calcViewportBoundaries, isA<Function>());
      canvas.setViewportTransform([2, 0, 0, 2, 0, 0]);

      _expectPoint(canvas.vptCoords.tl, 0, 0);
      _expectPoint(canvas.vptCoords.tr, canvas.getWidth() / 2, 0);
      _expectPoint(canvas.vptCoords.bl, 0, canvas.getHeight() / 2);
      _expectPoint(
          canvas.vptCoords.br, canvas.getWidth() / 2, canvas.getHeight() / 2);
    });

    test('calculates viewport boundaries correctly with zoom and translation',
        () {
      expect(canvas.calcViewportBoundaries, isA<Function>());
      canvas.setViewportTransform([2, 0, 0, 2, -60, 60]);

      _expectPoint(canvas.vptCoords.tl, 30, -30);
      _expectPoint(canvas.vptCoords.tr, 30 + canvas.getWidth() / 2, -30);
      _expectPoint(canvas.vptCoords.bl, 30, canvas.getHeight() / 2 - 30);
      _expectPoint(canvas.vptCoords.br, 30 + canvas.getWidth() / 2,
          canvas.getHeight() / 2 - 30);
    });

    test(
        'calculates viewport boundaries correctly with flipped zoom and translation',
        () {
      expect(canvas.calcViewportBoundaries, isA<Function>());
      canvas.setViewportTransform([2, 0, 0, -2, -60, 60]);
      canvas.calcViewportBoundaries();

      _expectPoint(canvas.vptCoords.tl, 30, -70);
      _expectPoint(canvas.vptCoords.tr, 130, -70);
      _expectPoint(canvas.vptCoords.bl, 30, 30);
      _expectPoint(canvas.vptCoords.br, 130, 30);
    });

    test('handles retina scaling correctly', () {
      canvas.enableRetinaScaling = true;
      config.configure({'devicePixelRatio': 1});
      var scaling = canvas.getRetinaScaling();
      expect(scaling, 1);

      config.configure({'devicePixelRatio': 2});
      scaling = canvas.getRetinaScaling();
      expect(scaling, 2);

      config.configure({'devicePixelRatio': 2});
      canvas.enableRetinaScaling = false;
      scaling = canvas.getRetinaScaling();
      expect(scaling, 1);
    });

    test('provides Node.js stream methods when in Node environment', () {},
        skip: 'Node.js only (node-canvas createPNGStream/createJPEGStream); '
            'the TS case is a no-op outside JSDOM');

    test('exports SVG with background color', () {
      final canvas2 = StaticCanvas();
      canvas2.backgroundColor = 'red';
      final svg = canvas2.toSVG();

      final expectedSVG = _svgDoc('300', '150', '0 0 300 150',
          '<rect x="0" y="0" width="100%" height="100%" fill="red"></rect>\n');

      expect(svg, equalsSVG(expectedSVG));
    });

    test('exports SVG with background, zoom and svgViewportTransformation', () {
      final canvas2 = StaticCanvas();
      canvas2.backgroundColor = 'blue';
      canvas2.svgViewportTransformation = true;
      canvas2.viewportTransform = [3, 0, 0, 3, 60, 30];

      final svg = canvas2.toSVG();

      final expectedSVG = _svgDoc('300', '150', '-20 -10 100 50',
          '<rect x="0" y="0" width="100%" height="100%" fill="blue"></rect>\n');

      expect(svg, equalsSVG(expectedSVG));
    });

    test('exports SVG with background gradient', () {
      final canvas2 = StaticCanvas();
      canvas2.backgroundColor = Gradient({
        'type': 'linear',
        'colorStops': [
          {'offset': 0, 'color': 'black'},
          {'offset': 1, 'color': 'white'},
        ],
        'coords': {'x1': 0, 'x2': 300, 'y1': 0, 'y2': 0},
      });

      final svg = canvas2.toSVG();

      final expectedSVG = _svgDoc(
        '300',
        '150',
        '0 0 300 150',
        '<rect transform="matrix(1 0 0 1 0 0) translate(150,75)" x="-150" y="-75" width="300" height="150" fill="url(#SVGID_0)"></rect>\n',
        '<linearGradient id="SVGID_0" gradientUnits="userSpaceOnUse" gradientTransform="matrix(1 0 0 1 0 0) matrix(1 0 0 1 -150 -75)"  x1="0" y1="0" x2="300" y2="0">\n<stop offset="0%" style="stop-color:black;"/>\n<stop offset="100%" style="stop-color:white;"/>\n</linearGradient>\n',
      );

      expect(svg, equalsSVG(expectedSVG));
    });

    test('exports SVG with background gradient and transforms', () {
      final canvas2 = StaticCanvas();
      canvas2.viewportTransform = [1, 2, 3, 4, 5, 6];
      canvas2.backgroundColor = Gradient({
        'type': 'linear',
        'gradientTransform': [0.2, 0.3, 0.4, 0.5, -3, -5],
        'colorStops': [
          {'offset': 0, 'color': 'black'},
          {'offset': 1, 'color': 'white'},
        ],
        'coords': {'x1': 0, 'x2': 300, 'y1': 0, 'y2': 0},
      });
      final svg = canvas2.toSVG();
      final expectedSVG = _svgDoc(
        '300',
        '150',
        '-5 -1.5 300 37.5',
        '<rect transform="matrix(-2 1 1.5 -0.5 1 -2) translate(150,75)" x="-150" y="-75" width="300" height="150" fill="url(#SVGID_0)"></rect>\n',
        '<linearGradient id="SVGID_0" gradientUnits="userSpaceOnUse" gradientTransform="matrix(1 2 3 4 5 6) matrix(0.2 0.3 0.4 0.5 -153 -23.75)"  x1="0" y1="0" x2="300" y2="0">\n<stop offset="0%" style="stop-color:black;"/>\n<stop offset="100%" style="stop-color:white;"/>\n</linearGradient>\n',
      );

      expect(svg, equalsSVG(expectedSVG));
    });

    test('exports SVG with background pattern', () {
      final canvas2 = StaticCanvas();

      final img =
          getFabricDocument().createElement('img') as web.HTMLImageElement;
      img.src = 'a.jpg';
      canvas2.backgroundColor = Pattern({
        'repeat': 'repeat',
        'source': img,
      });

      final svg = canvas2.toSVG();

      final expectedSVG = _svgDoc(
        '300',
        '150',
        '0 0 300 150',
        '<rect transform="matrix(1 0 0 1 0 0) translate(150,75)" x="-150" y="-75" width="300" height="150" fill="url(#SVGID_0)"></rect>\n',
        '<pattern id="SVGID_0" x="0" y="0" width="0" height="0">\n<image x="0" y="0" width="0" height="0" xlink:href="${img.src}"></image>\n</pattern>\n',
      );

      expect(svg, equalsSVG(expectedSVG));
    });

    test('handles requestRenderAll and cancelRequestedRender correctly', () {
      final canvas2 = StaticCanvas();

      // PORT NOTE: TS starts with `undefined`; the Dart field is a non-null
      // `int` initialised to 0 (meaning "no render requested").
      expect(canvas2.nextRenderHandle, 0);

      canvas2.requestRenderAll();
      expect(canvas2.nextRenderHandle, isNot(0));

      canvas2.cancelRequestedRender();
      expect(canvas2.nextRenderHandle, 0);
    });
  });

  group('malicious tests', () {
    test('from JSON to svg', () async {
      final canvas = StaticCanvas();
      final maliciousJSON = {
        'objects': [
          {
            'type': 'rect',
            'id': '"><set onbegin="alert(1)"/>',
            'width': 100,
            'height': 100,
            'fill': 'red',
          },
        ],
      };
      await canvas.loadFromJSON(maliciousJSON);
      final svg = canvas.toSVG();
      expect(svg, isNot(contains('onbegin="alert(1)"')));
    });
  });
}

/// TS: `StaticCanvas.getDefaults().viewportTransform`.
List<double> toVpt(Map<String, dynamic> defaults) =>
    List<double>.from(defaults['viewportTransform'] as List);
