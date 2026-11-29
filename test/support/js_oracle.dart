// DIAGNOSTIC ONLY (never used by committed tests' assertions): runs the
// upstream fabric.js build (`test/assets/upstream_fabric/index.min.js`, an
// unmodified copy of fabric.js 7.5.0-beta.1) inside the same Chrome as the Dart tests, so a
// golden mismatch can be classified:
//
//  * upstream JS ALSO mismatches the golden by a similar ratio → platform
//    difference (fonts / rasterizer). Generate a `snapshots_local/` golden
//    from the JS output (see `golden.dart`).
//  * upstream JS matches the golden but Dart does not → port bug: fix lib/.
//
// Usage inside a browser test:
//   final js = await renderUpstream('''
//     const rect = new fabric.Rect({width: 10, height: 10});
//     canvas.add(rect);
//   ''', width: 100, height: 100);
//   print(await compareWithGolden(js, dir, name));
//   print('JS_ORACLE ${js.toDataUrl()}');
@TestOn('browser')
library;

import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:test/test.dart';
import 'package:web/web.dart' as web;

import 'golden.dart';

Future<void>? _loading;

/// Injects the upstream UMD build (sets `globalThis.fabric`).
Future<void> loadUpstreamFabric() => _loading ??= () async {
      final completer = Completer<void>();
      final script = web.document.createElement('script')
          as web.HTMLScriptElement
        ..src = packageRootUri()
            .resolve('test/assets/upstream_fabric/index.min.js')
            .toString();
      script.onload = ((web.Event _) => completer.complete()).toJS;
      script.onerror = ((web.Event _) =>
          completer.completeError('cannot load fabric.js')).toJS;
      web.document.head!.append(script);
      await completer.future;
    }();

@JS('Function')
external JSFunction _newFunction(JSString a, JSString b, JSString body);

/// Runs [jsBody] (the TS `renderFunction` body with types stripped; it can
/// use `canvas`, `fabric` and `await`, and may `return` a dataURL) against a
/// fresh upstream `fabric.Canvas` configured like the e2e rendering harness,
/// and returns the composited screenshot (or the decoded returned dataURL).
Future<RgbaImage> renderUpstream(String jsBody,
    {required int width,
    required int height,
    bool? enableGLFiltering,
    Map<String, Object?>? canvasOptions}) async {
  await loadUpstreamFabric();
  final fabric = globalContext['fabric'] as JSObject;
  if (enableGLFiltering != null) {
    final config = fabric['config'] as JSObject;
    config.callMethod(
        'configure'.toJS, {'enableGLFiltering': enableGLFiltering}.jsify());
  }
  final el = web.document.createElement('canvas') as web.HTMLCanvasElement
    ..width = 800
    ..height = 600;
  web.document.body!.append(el);
  final ctor = fabric['Canvas'] as JSFunction;
  final canvas = ctor.callAsConstructor<JSObject>(
      el, {'enableRetinaScaling': false, ...?canvasOptions}.jsify());
  canvas['backgroundColor'] = 'white'.toJS;
  canvas.callMethod(
      'setDimensions'.toJS, {'width': width, 'height': height}.jsify());
  final fn = _newFunction('canvas'.toJS, 'fabric'.toJS,
      'return (async () => {\n$jsBody\n})();'.toJS);
  final promise = fn.callAsFunction(null, canvas, fabric) as JSPromise<JSAny?>;
  final out = await promise.toDart;
  RgbaImage result;
  if (out != null && out.isA<JSString>()) {
    result = decodeDataUrl((out as JSString).toDart);
  } else {
    canvas.callMethod('renderAll'.toJS);
    final lower = canvas['lowerCanvasEl'] as web.HTMLCanvasElement;
    final upper = canvas['upperCanvasEl'] as web.HTMLCanvasElement;
    final c = web.document.createElement('canvas') as web.HTMLCanvasElement
      ..width = width
      ..height = height;
    final ctx = c.getContext('2d') as web.CanvasRenderingContext2D;
    ctx.fillStyle = 'white'.toJS;
    ctx.fillRect(0, 0, width, height);
    ctx.drawImage(lower, 0, 0, width, height);
    ctx.drawImage(upper, 0, 0, width, height);
    result = canvasPixels(c);
  }
  canvas.callMethod('dispose'.toJS);
  return result;
}
