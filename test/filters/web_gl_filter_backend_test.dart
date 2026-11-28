// Port of fabric.js `src/filters/WebGLFilterBackend.spec.ts`.
@TestOn('browser')
library;

import 'dart:js_interop';

import 'package:fabric_dart/src/config.dart';
import 'package:fabric_dart/src/env/index.dart';
import 'package:fabric_dart/src/filters/brightness.dart';
import 'package:fabric_dart/src/filters/canvas2d_filter_backend.dart';
import 'package:fabric_dart/src/filters/filter_backend.dart';
import 'package:fabric_dart/src/filters/typedefs.dart';
import 'package:fabric_dart/src/filters/web_gl_filter_backend.dart';
import 'package:fabric_dart/src/util/misc/dom.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

void main() {
  group('WebGL', () {
    tearDown(() {
      config.restoreDefaults();
    });

    test('types shader cache entries as possibly missing', () {
      // PORT NOTE: TS checks the type with `expectTypeOf`; in Dart a
      // `Map<String, TWebGLProgramCacheItem>` lookup is statically
      // `TWebGLProgramCacheItem?`, which this assignment proves at compile time.
      final TProgramCache cache = {};
      final TWebGLProgramCacheItem? entry = cache['missing'];
      expect(entry, isNull);
    });

    test('initFilterBackend exists', () {
      expect(initFilterBackend, isA<Function>(),
          reason: 'initFilterBackend is a function');
    });

    test('initFilterBackend node', () {
      expect(initFilterBackend(), isA<Canvas2dFilterBackend>(),
          reason: 'should init 2d backend on node');
    }, skip: 'jsdom/node only (context.skip(!isJSDOM())); tests run in Chrome');

    test('initFilterBackend browser', () {
      expect(config.enableGLFiltering, isTrue,
          reason: 'enableGLFiltering should be enabled by default');
      final probe = getEnv().WebGLProbe;
      probe.queryWebGL(createCanvasElement());
      final webglAvailable = probe.isSupported(config.textureSize);
      if (webglAvailable) {
        expect(initFilterBackend(), isA<WebGLFilterBackend>(),
            reason: 'should init webGL backend on browser');
      } else {
        // PORT NOTE: headless browsers may run without WebGL.
        expect(initFilterBackend(), isA<Canvas2dFilterBackend>());
      }
      config.configure({'textureSize': 1 << 30});
      expect(initFilterBackend(), isA<Canvas2dFilterBackend>(),
          reason: 'should fallback to 2d backend if textureSize is too big');
      config.restoreDefaults();
      config.configure({'enableGLFiltering': false});
      expect(initFilterBackend(), isA<Canvas2dFilterBackend>(),
          reason: 'should init 2d backend if enableGLFiltering is false');
    });

    test('WebGL pipeline applies a filter', () {
      final probe = getEnv().WebGLProbe;
      probe.queryWebGL(createCanvasElement());
      if (!probe.isSupported(256)) {
        markTestSkipped('WebGL not available');
        return;
      }
      final backend = WebGLFilterBackend({'tileSize': 256});
      final source = createCanvasElement()
        ..width = 2
        ..height = 2;
      final sctx = source.getContext('2d')! as web.CanvasRenderingContext2D;
      sctx.fillStyle = 'rgb(100, 100, 100)'.toJS;
      sctx.fillRect(0, 0, 2, 2);
      final target = createCanvasElement()
        ..width = 2
        ..height = 2;
      final state = backend.applyFilters([
        Brightness({'brightness': 0.2})
      ], source, 2, 2, target, 'key');
      expect(state, isNotNull);
      expect(backend.textureCache.containsKey('key'), isTrue);
      final tctx = target.getContext('2d')! as web.CanvasRenderingContext2D;
      final px = tctx.getImageData(0, 0, 1, 1).data.toDart;
      expect(px[0], closeTo(151, 2));
      backend.evictCachesForKey('key');
      expect(backend.textureCache.containsKey('key'), isFalse);
    });
  });
}
