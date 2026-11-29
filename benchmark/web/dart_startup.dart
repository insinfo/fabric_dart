// Startup benchmark, Dart side. MIRROR OF the inline script of startup_js.html.
// Minimal app (tree shaken by dart2js): what a real app that only creates a
// StaticCanvas with a Rect would ship.
import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:fabric_dart/fabric_dart.dart';
import 'package:web/web.dart' as web;

void main() {
  final tLib = web.window.performance.now();
  final el = web.document.createElement('canvas') as web.HTMLCanvasElement;
  el.width = 1000;
  el.height = 800;
  web.document.body!.append(el);
  final canvas = StaticCanvas(el, {
    'width': 1000,
    'height': 800,
    'enableRetinaScaling': false,
    'renderOnAddRemove': false,
  });
  canvas.add([
    Rect({'left': 10, 'top': 10, 'width': 100, 'height': 60, 'fill': '#4363d8'})
  ]);
  canvas.renderAll();
  canvas.getContext().getImageData(0, 0, 1, 1);
  final tReady = web.window.performance.now();
  final script = (globalContext['__startupScript'] as JSString).toDart;
  final entries = web.window.performance
      .getEntriesByName(Uri.base.resolve(script).toString())
      .toDart;
  final entry =
      entries.isEmpty ? null : entries.first as web.PerformanceResourceTiming;
  globalContext['__startup'] = jsonEncode({
    't0': (globalContext['__t0'] as JSNumber).toDartDouble,
    'libEvaluated': tLib,
    'ready': tReady,
    'fetchStart': entry?.fetchStart,
    'responseEnd': entry?.responseEnd,
    'transferSize': entry?.transferSize,
    'decodedBodySize': entry?.decodedBodySize,
  }).toJS;
}
