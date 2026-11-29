// Port of fabric.js `src/filters/utils.ts`.

import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import '../env/index.dart';
import '../util/misc/dom.dart';
import 'typedefs.dart';
import 'web_gl_filter_backend.dart';

bool isWebGLPipelineState(TPipelineState options) {
  return options is TWebGLPipelineState;
}

/// Pick a method to copy data from GL context to 2d canvas.  In some browsers using
/// drawImage should be faster, but is also bugged for a small combination of old hardware
/// and drivers.
/// putImageData is faster than drawImage for that specific operation.
bool isPutImageFaster(int width, int height) {
  // PORT NOTE: `createCanvasElementFor({ width, height })`.
  final targetCanvas = createCanvasElement()
    ..width = width
    ..height = height;
  final sourceCanvas = createCanvasElement();
  final gl = sourceCanvas.getContext('webgl') as web.WebGLRenderingContext;

  final imageBuffer = JSArrayBuffer(width * height * 4);

  // PORT NOTE: TS calls the prototype methods with a fake `this`
  // (`{ imageBuffer }`); Dart uses a bare backend instance instead.
  final testContext = WebGLFilterBackend.$bare()..imageBuffer = imageBuffer;
  final testPipelineState = TWebGLPipelineState(
    filterBackend: testContext,
    originalWidth: width,
    originalHeight: height,
    sourceWidth: width,
    sourceHeight: height,
    destinationWidth: width,
    destinationHeight: height,
    context: gl,
    sourceTexture: null,
    targetTexture: null,
    originalTexture: null,
    passes: 0,
    aPosition: Float32List(0),
    programCache: {},
    pass: 0,
    targetCanvas: targetCanvas,
  );
  num startTime;

  startTime = getFabricWindow().performance.now();
  testContext.copyGLTo2D(gl, testPipelineState);
  final drawImageTime = getFabricWindow().performance.now() - startTime;

  startTime = getFabricWindow().performance.now();
  testContext.copyGLTo2DPutImageData(gl, testPipelineState);
  final putImageDataTime = getFabricWindow().performance.now() - startTime;

  return drawImageTime > putImageDataTime;
}

// ---------------------------------------------------------------------------
// PORT NOTE: helpers that emulate JS typed-array semantics. Not part of the
// TS module, but needed by the Canvas2D implementations of the filters.
// ---------------------------------------------------------------------------

/// JS read `data[i]` of a typed array: out of range yields `undefined`, which
/// behaves as `NaN` in arithmetic.
double pixelAt(List<int> data, int i) =>
    (i >= 0 && i < data.length) ? data[i].toDouble() : double.nan;

/// JS store into a `Uint8ClampedArray`: NaN -> 0, clamp to [0, 255],
/// round half to even.
///
/// PORT NOTE: takes a concrete `double` (all the filter arithmetic is in
/// doubles) so that dart2js emits plain number operations.
int toUint8Clamped(double value) {
  // `!(value > 0)` is also true for NaN.
  if (!(value > 0)) {
    return 0;
  }
  if (value >= 255) {
    return 255;
  }
  // value is in (0, 255): truncation is the floor.
  final f = value.toInt();
  final diff = value - f;
  if (diff < 0.5) {
    return f;
  }
  if (diff > 0.5) {
    return f + 1;
  }
  return f.isEven ? f : f + 1;
}

/// JS store into a `Uint8Array`: ToUint8 (truncate, modulo 256, NaN -> 0).
int toUint8(num value) {
  if (value.isNaN || value.isInfinite) {
    return 0;
  }
  return value.truncate() & 0xff;
}

/// Writes [value] into a `Uint8ClampedArray` view with JS semantics
/// (out of range writes are ignored).
void setPixel(List<int> data, int i, num value) {
  if (i >= 0 && i < data.length) {
    data[i] = toUint8Clamped(value.toDouble());
  }
}

/// The pixel buffer of [imageData] as a Dart list.
///
/// PORT NOTE: with dart2js/DDC `toDart` is a zero-copy view, so writes are
/// visible on the `ImageData` like in JS.
Uint8ClampedList imageDataPixels(web.ImageData imageData) =>
    imageData.data.toDart;

/// PORT NOTE: the pixel buffer of an `ImageData` seen as the JS
/// `Uint8ClampedArray` it is: `store[i] = value` is the TS `data[i] = value`,
/// the double is converted by the typed array itself (NaN -> 0, clamp to
/// [0, 255], round half to even), so the result is the one of the TS by
/// definition and the hot loops avoid calling [toUint8Clamped] (its Dart
/// emulation) for every channel.
extension type ClampedPixelStore._(JSUint8ClampedArray _array)
    implements JSObject {
  external void operator []=(int index, double value);
}

/// [ClampedPixelStore] view of the pixels of [imageData] (the same buffer as
/// [imageDataPixels]).
ClampedPixelStore imageDataPixelStore(web.ImageData imageData) =>
    ClampedPixelStore._(imageData.data);

/// Converts a list of numbers to a JS `Float32Array`, as accepted by the
/// `uniform*fv` / `uniformMatrix*fv` WebGL calls.
JSFloat32Array toFloat32JS(List<num> values) =>
    Float32List.fromList(values.map((v) => v.toDouble()).toList()).toJS;

/// JS truthiness of a value returned by a WebGL getter
/// (e.g. `gl.getShaderParameter(shader, gl.COMPILE_STATUS)`).
bool jsAnyTruthy(JSAny? value) {
  if (value == null) return false;
  if (value.typeofEquals('boolean')) return (value as JSBoolean).toDart;
  if (value.typeofEquals('number')) {
    final n = (value as JSNumber).toDartDouble;
    return n != 0 && !n.isNaN;
  }
  if (value.typeofEquals('string')) return (value as JSString).toDart != '';
  return true;
}
