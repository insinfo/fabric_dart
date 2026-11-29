// Browser-side golden image helpers for the ported Playwright visual tests
// (`packages/e2e`). Replaces Playwright `expect(buffer).toMatchSnapshot()`
// for tests that run inside `dart test -p chrome`.
//
// * Goldens are the upstream PNGs, copied to `test/e2e/<path>/snapshots/`.
// * A golden in `test/e2e/<path>/snapshots_local/` (same relative name)
//   overrides the upstream one. Only add one when the upstream fabric.js
//   build, rendered in this same Chrome (see `js_oracle.dart`), ALSO fails the
//   upstream golden, i.e. the difference is platform (fonts/rasterizer) and not
//   a port bug. Generate it from the upstream JS output, never from the Dart
//   output.
// * Comparison: `pixelmatch` with threshold 0.2, failing when the ratio of
//   different pixels is above `maxDiffPixelRatio` (Playwright semantics).
@TestOn('browser')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:fabric_dart/src/canvas/canvas.dart';
import 'package:fabric_dart/src/canvas/static_canvas.dart';
import 'package:image/image.dart' as img;
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

import 'pixelmatch.dart';

/// A decoded RGBA image.
class RgbaImage {
  RgbaImage(this.width, this.height, this.data);
  final int width;
  final int height;
  final Uint8List data;

  /// Encodes as a `data:image/png;base64,` url (for diagnostics).
  String toDataUrl() {
    final image = img.Image.fromBytes(
        width: width,
        height: height,
        bytes: data.buffer,
        numChannels: 4,
        order: img.ChannelOrder.rgba);
    return 'data:image/png;base64,${base64Encode(img.encodePng(image))}';
  }
}

/// Decodes PNG bytes to RGBA (same as Playwright reading the PNG file).
RgbaImage decodePngBytes(Uint8List bytes) {
  final decoded = img.decodePng(bytes);
  if (decoded == null) throw StateError('Invalid PNG');
  final rgba = decoded.convert(numChannels: 4, format: img.Format.uint8);
  final data = rgba.getBytes(order: img.ChannelOrder.rgba);
  return RgbaImage(rgba.width, rgba.height, Uint8List.fromList(data));
}

/// TS `dataURLOutputToBuffer` + PNG decode.
RgbaImage decodeDataUrl(String dataUrl) {
  final base64Data =
      dataUrl.replaceFirst(RegExp(r'^data:image/png;base64,'), '');
  return decodePngBytes(base64Decode(base64Data));
}

/// Root of the package as served by `dart test -p chrome`.
Uri packageRootUri() {
  final base = Uri.base;
  final path = base.path;
  final idx = path.lastIndexOf('/test/');
  return base.replace(path: path.substring(0, idx + 1), query: '');
}

/// Fetches a file relative to the package root (e.g. `test/e2e/...png`).
Future<Uint8List> fetchPackageBytes(String relativePath) async {
  final url = packageRootUri().resolve(relativePath).toString();
  final res = await web.window.fetch(url.toJS).toDart;
  if (!res.ok) {
    throw StateError('Failed to fetch $url (${res.status})');
  }
  final buffer = await res.arrayBuffer().toDart;
  return buffer.toDart.asUint8List();
}

Future<bool> packageFileExists(String relativePath) async {
  final url = packageRootUri().resolve(relativePath).toString();
  final res =
      await web.window.fetch(url.toJS, web.RequestInit(method: 'HEAD')).toDart;
  return res.ok;
}

/// Reads the pixels of a canvas element.
RgbaImage canvasPixels(web.HTMLCanvasElement el) {
  final ctx = el.getContext('2d') as web.CanvasRenderingContext2D;
  final data = ctx.getImageData(0, 0, el.width, el.height).data.toDart;
  return RgbaImage(
      el.width,
      el.height,
      Uint8List.fromList(
          data.buffer.asUint8List(data.offsetInBytes, data.length)));
}

/// Waits for the next animation frames, so pending `requestRenderAll` calls
/// have run (Playwright screenshots happen after the next frame).
Future<void> nextAnimationFrames([int count = 2]) async {
  for (var i = 0; i < count; i++) {
    final c = Completer<void>();
    web.window.requestAnimationFrame(((JSNumber _) => c.complete()).toJS);
    await c.future;
  }
}

/// Equivalent of Playwright `canvasUtil.screenshot()`: a screenshot of the
/// fabric wrapper element (`[data-fabric="wrapper"]`, white background from
/// the e2e site css) with the lower and upper canvas composited on top, at
/// the canvas css size.
RgbaImage screenshotCanvas(StaticCanvas canvas, {bool whiteBackground = true}) {
  final w = canvas.width.round();
  final h = canvas.height.round();
  final out = web.document.createElement('canvas') as web.HTMLCanvasElement
    ..width = w
    ..height = h;
  final ctx = out.getContext('2d') as web.CanvasRenderingContext2D;
  if (whiteBackground) {
    ctx.fillStyle = 'white'.toJS;
    ctx.fillRect(0, 0, w, h);
  }
  ctx.drawImage(canvas.lowerCanvasEl!, 0, 0, w, h);
  if (canvas is Canvas) {
    ctx.drawImage(canvas.upperCanvasEl, 0, 0, w, h);
  }
  return canvasPixels(out);
}

/// Compares [actual] with the golden `<dir>/snapshots/<name>` (or the
/// `snapshots_local` override). [dir] is relative to the package root, e.g.
/// `test/e2e/visual_output/rendering`.
Future<SnapshotComparison> compareWithGolden(
    RgbaImage actual, String dir, String name) async {
  final local = '$dir/snapshots_local/$name';
  final golden =
      await packageFileExists(local) ? local : '$dir/snapshots/$name';
  final expected = decodePngBytes(await fetchPackageBytes(golden));
  return compareRgba(actual.data, actual.width, actual.height, expected.data,
      expected.width, expected.height);
}

/// TS `expect(buffer).toMatchSnapshot({ name, maxDiffPixelRatio })`.
///
/// On failure prints `E2E_ACTUAL <name> <dataUrl>` so the rendered output can
/// be extracted from the test log for inspection.
Future<void> expectMatchesGolden(RgbaImage actual, String dir, String name,
    {double maxDiffPixelRatio = 0.02}) async {
  final result = await compareWithGolden(actual, dir, name);
  if (!result.passes(maxDiffPixelRatio)) {
    print('E2E_ACTUAL $name ${actual.toDataUrl()}');
    fail('snapshot "$name" does not match: $result, '
        'allowed ratio $maxDiffPixelRatio');
  }
}
