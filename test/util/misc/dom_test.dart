// Port of fabric.js `src/util/misc/dom.spec.ts`.
@TestOn('browser')
library;

import 'dart:js_interop';

import 'package:fabric_dart/src/env/index.dart';
import 'package:fabric_dart/src/typedefs.dart';
import 'package:fabric_dart/src/util/misc/dom.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

void main() {
  group('DOM utils', () {
    group('toBlob', () {
      test('toBlob without format', () async {
        final canvas = createCanvasElement();
        final blob = await toBlob(canvas);
        expect(blob, isA<web.Blob>());
        expect(blob?.type, 'image/png');
      });
      test('toBlob png', () async {
        final canvas = createCanvasElement();
        final blob = await toBlob(canvas, 'png');
        expect(blob, isA<web.Blob>());
        expect(blob?.type, 'image/png');
      });
      test('toBlob jpeg', () async {
        final canvas = createCanvasElement();
        final blob = await toBlob(canvas, 'jpeg');
        expect(blob, isA<web.Blob>());
        expect(blob?.type, 'image/jpeg');
      });
    });

    group('copyCanvasElement', () {
      test('correctly copies a canvas element with its content', () {
        final c = createCanvasElement();
        c.width = 10;
        c.height = 20;
        final ctx = c.getContext('2d') as web.CanvasRenderingContext2D;
        ctx.fillStyle = 'red'.toJS;
        ctx.fillRect(0, 0, 10, 10);

        final b = copyCanvasElement(c);

        expect(b.width, 10, reason: 'width has been copied');
        expect(b.height, 20, reason: 'height has been copied');

        final data = (b.getContext('2d') as web.CanvasRenderingContext2D)
            .getImageData(1, 1, 1, 1)
            .data
            .toDart;
        expect(data[0], 255, reason: 'red color has been copied');
        expect(data[1], 0, reason: 'red color has been copied');
        expect(data[2], 0, reason: 'red color has been copied');
        expect(data[3], 255, reason: 'red color has been copied');
      });
    });

    group('createCanvasElement', () {
      test('creates a canvas element with a context', () {
        final element = createCanvasElement();

        expect(element.getContext('2d'), isNotNull);
      });
    });

    group('createImage', () {
      test('creates an empty image element', () {
        final element = createImage();

        expect(element.naturalHeight, 0);
        expect(element.naturalWidth, 0);
      });
    });

    // Extra (port phase) cases kept from the former aggregated
    // `test/util/misc/misc_test.dart`.
    test('env / dom (port extra)', () {
      expect(getFabricDocument(), isNotNull);
      final canvas = createCanvasElement();
      canvas.width = 10;
      canvas.height = 20;
      final sized = createCanvasElementFor(TSize(width: 3, height: 4));
      expect(sized.width, 3);
      expect(sized.height, 4);
      expect(isHTMLCanvas(canvas), isTrue);
      expect(isHTMLCanvas('canvas'), isFalse);
      expect(toDataURL(canvas, 'png'), startsWith('data:image/png'));
    });
  });
}
