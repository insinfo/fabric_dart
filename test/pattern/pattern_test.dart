// Port of fabric.js `src/Pattern/Pattern.spec.ts`.
@TestOn('browser')
library;

import 'dart:async';
import 'dart:js_interop';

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
              completer.completeError(StateError('failed to load $src')))
          .toJS;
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
      final object = createPattern().toObject();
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
      final canvas =
          web.document.createElement('canvas') as web.HTMLCanvasElement;
      final ctx = canvas.getContext('2d') as web.CanvasRenderingContext2D;
      final created = pattern.toLive(ctx);
      expect(created, isNotNull);
      expect(created.isA<web.CanvasPattern>(), true);
    });

    test('serializes and deserializes correctly with image source', () async {
      final obj = createPattern().toObject();
      final patternDeserialized = await Pattern.fromObject(obj);
      expect(patternDeserialized.source, isNotNull);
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

    test('attribute injection escapes correctly the src', () {
      // PORT NOTE: vitest mocks the `src` getter; here a canvas-free image
      // with an attribute-breaking src is used instead.
      final source = web.document.createElement('img') as web.HTMLImageElement;
      source.width = 10;
      source.height = 10;
      source.src = 'x"><svg onload=alert(1)>';
      final pattern = Pattern({'source': source});
      final svg = pattern.toSVG(TSize(width: 100, height: 100));
      expect(svg, isNot(contains('"><svg')));
    });
  });
}
