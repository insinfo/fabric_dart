// Port of fabric.js `src/Pattern/Pattern.spec.ts`.
@TestOn('browser')
library;

import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:fabric_dart/src/canvas/static_canvas.dart';
import 'package:fabric_dart/src/pattern/pattern.dart';
import 'package:fabric_dart/src/shapes/rect.dart';
import 'package:fabric_dart/src/typedefs.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

import '../support/matchers.dart';

void main() {
  group('Pattern', () {
    const IMG_SRC = '../fixtures/greyfloral.png';

    Future<void> setSrc(web.HTMLImageElement img, String src) {
      final completer = Completer<void>();
      img.onload = ((web.Event _) => completer.complete()).toJS;
      img.onerror = ((web.Event _) =>
          completer.completeError(StateError('failed to load $src'))).toJS;
      img.src = src;
      return completer.future;
    }

    late web.HTMLImageElement img;

    setUpAll(() async {
      img = web.document.createElement('img') as web.HTMLImageElement;
      await setSrc(img, IMG_SRC);
    });

    Pattern createPattern() => Pattern({'source': img});

    test('constructor initializes correctly', () {
      expect(createPattern(), isA<Pattern>());
    });

    test('has correct default properties', () {
      final pattern = createPattern();
      expect(pattern.source, img);
      expect(pattern.repeat, 'repeat');
      expect(pattern.offsetX, 0);
      expect(pattern.offsetY, 0);
      expect(pattern.crossOrigin, '');
    });

    test('converts to object correctly', () {
      final pattern = createPattern();
      expect(pattern.toObject, isA<Function>());
      final object = pattern.toObject();
      expect((object['source'] as String).indexOf('fixtures/greyfloral.png'),
          greaterThan(-1));
      expect(object['repeat'], 'repeat');
      expect(object['offsetX'], 0);
      expect(object['offsetY'], 0);
      expect(object['patternTransform'], isNull);
    });

    test('includes custom props in toObject', () {
      final pattern = createPattern();
      pattern.patternTransform = [1, 0, 0, 2, 0, 0];
      pattern.assign({'id': 'myId'});
      final object = pattern.toObject(['id']);
      expect(object['id'], 'myId');
      expect(object['patternTransform'], equals(pattern.patternTransform));
    });

    test('includes crossOrigin in toObject', () {
      final pattern = Pattern({'source': img, 'crossOrigin': 'anonymous'});
      expect(pattern.toObject()['crossOrigin'], 'anonymous');
    });

    test('preserves crossOrigin when creating from object', () async {
      final patternEnlived = await Pattern.fromObject({
        'source': IMG_SRC,
        'crossOrigin': 'anonymous',
        'type': 'pattern',
      });
      final object = patternEnlived.toObject();
      final patternAgain = await Pattern.fromObject(object);
      expect(patternAgain.crossOrigin, 'anonymous');
    });

    test('produces pattern with toLive', () {
      final pattern = createPattern();
      final canvas = StaticCanvas(null, {'enableRetinaScaling': false});
      final patternHTML = canvas.contextContainer!.createPattern(img, 'repeat');
      expect(pattern.toLive, isA<Function>());
      final created = pattern.toLive(canvas.contextContainer!);
      expect(created!.toString(), patternHTML!.toString());
      expect(created.isA<web.CanvasPattern>(), true);
    });

    test('serializes and deserializes correctly with image source', () async {
      final obj = createPattern().toObject();
      final patternDeserialized = await Pattern.fromObject(obj);
      // TS: `typeof patternDeserialized.source === 'object'`.
      expect(patternDeserialized.source, isA<JSObject>());
      expect(patternDeserialized.repeat, 'repeat');
    });

    String expectedSVG(String x, String y, String w, String h) =>
        '<pattern id="SVGID_0" x="$x" y="$y" width="$w" height="$h">\n<image x="0" y="0" width="150" height="124" xlink:href="${img.src}"></image>\n</pattern>\n';

    TSize rectSize() {
      final rect = Rect({'width': 500, 'height': 500});
      return TSize(width: rect.width, height: rect.height);
    }

    test('converts to SVG with default repeat', () {
      expect(createPattern().toSVG(rectSize()),
          equalsSVG(expectedSVG('0', '0', '0.3', '0.248')));
    });

    test('converts to SVG with repeat-y', () {
      final pattern = createPattern()..repeat = 'repeat-y';
      expect(pattern.toSVG(rectSize()),
          equalsSVG(expectedSVG('0', '0', '1', '0.248')));
    });

    test('converts to SVG with repeat-x', () {
      final pattern = createPattern()..repeat = 'repeat-x';
      expect(pattern.toSVG(rectSize()),
          equalsSVG(expectedSVG('0', '0', '0.3', '1')));
    });

    test('converts to SVG with no-repeat', () {
      final pattern = createPattern()..repeat = 'no-repeat';
      expect(pattern.toSVG(rectSize()),
          equalsSVG(expectedSVG('0', '0', '1', '1')));
    });

    test('converts to SVG with no-repeat and offset', () {
      final pattern = createPattern()
        ..repeat = 'no-repeat'
        ..offsetX = 50
        ..offsetY = -50;
      expect(pattern.toSVG(rectSize()),
          equalsSVG(expectedSVG('0.1', '-0.1', '1.1', '1.1')));
    });

    test('initializes pattern from object correctly', () async {
      final obj = await Rect.fromObject({
        'fill': {
          'type': 'Pattern',
          'source':
              'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z/C/HgAGgwJ/lK3Q6wAAAABJRU5ErkJggg==',
        },
      });
      expect(obj.fill, isA<Pattern>());
    });

    group('attribute injection', () {
      test('escapes correctly the src', () {
        final source =
            web.document.createElement('img') as web.HTMLImageElement;
        source.width = 10;
        source.height = 10;
        // TS: `vi.spyOn(source, 'src', 'get').mockReturnValue(...)`, emulated
        // with an own `src` getter defined on the element.
        final descriptor = JSObject()
          ..['get'] = (() => '"><svg onload=alert(1)>'.toJS).toJS
          ..['configurable'] = true.toJS;
        (globalContext['Object']! as JSObject)
            .callMethod('defineProperty'.toJS, source, 'src'.toJS, descriptor);
        final pattern = Pattern({'source': source});
        final svg = pattern.toSVG(TSize(width: 100, height: 100));
        expect(svg,
            contains('xlink:href="&quot;&gt;&lt;svg onload=alert(1)&gt;"'));
      });
    });
  });
}
