// Port of fabric.js `src/util/misc/dom.ts`.

import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

import '../../env/index.dart';
import '../../typedefs.dart';
import '../internals/console.dart';

/// Creates canvas element
/// @return {CanvasElement} initialized canvas element
web.HTMLCanvasElement createCanvasElement() {
  final element = getFabricDocument().createElement('canvas');
  // TS: `typeof element.getContext === 'undefined'` (duck typing, so that
  // canvases created by another realm's document, e.g. an iframe, pass).
  if (!(element as JSObject).has('getContext')) {
    throw FabricError('Failed to create `canvas` element');
  }
  return element as web.HTMLCanvasElement;
}

/// Creates image element (works on client and node)
/// @return {HTMLImageElement} HTML image element
web.HTMLImageElement createImage() =>
    getFabricDocument().createElement('img') as web.HTMLImageElement;

/// Creates a canvas element that is a copy of another and is also painted
/// @param {CanvasElement} canvas to copy size and content of
/// @return {CanvasElement} initialized canvas element
web.HTMLCanvasElement copyCanvasElement(web.HTMLCanvasElement canvas) {
  final newCanvas = createCanvasElementFor(canvas);
  (newCanvas.getContext('2d') as web.CanvasRenderingContext2D?)
      ?.drawImage(canvas, 0, 0);
  return newCanvas;
}

/// Creates a canvas element as big as another
/// @param {CanvasElement} canvas to copy size and content of
/// @return {CanvasElement} initialized canvas element
///
/// [canvas] is a `web.HTMLCanvasElement`, `web.ImageData`,
/// `web.HTMLImageElement` or a [TSize].
web.HTMLCanvasElement createCanvasElementFor(Object canvas) {
  final newCanvas = createCanvasElement();
  num width, height;
  if (canvas is TSize) {
    width = canvas.width;
    height = canvas.height;
  } else {
    final js = canvas as JSObject;
    if (js.isA<web.HTMLCanvasElement>()) {
      width = (js as web.HTMLCanvasElement).width;
      height = js.height;
    } else if (js.isA<web.HTMLImageElement>()) {
      width = (js as web.HTMLImageElement).width;
      height = js.height;
    } else {
      width = (js as web.ImageData).width;
      height = js.height;
    }
  }
  newCanvas.width = width.toInt();
  newCanvas.height = height.toInt();
  return newCanvas;
}

/// since 2.6.0 moved from canvas instance to utility.
/// possibly useless
/// @param {CanvasElement} canvasEl to copy size and content of
/// @param {String} format 'jpeg' or 'png', in some browsers 'webp' is ok too
/// @param {number} quality <= 1 and > 0
/// @return {String} data url
String toDataURL(
  web.HTMLCanvasElement canvasEl,
  ImageFormat format, [
  num? quality,
]) =>
    quality == null
        ? canvasEl.toDataURL('image/$format')
        : canvasEl.toDataURL('image/$format', quality.toJS);

/// TS: `canvas is HTMLCanvasElement` (accepts a `String` id or an element).
bool isHTMLCanvas(Object? canvas) =>
    canvas != null &&
    canvas is! String &&
    canvas is JSObject &&
    canvas.isA<web.HTMLCanvasElement>();

Future<web.Blob?> toBlob(
  web.HTMLCanvasElement canvasEl, [
  ImageFormat? format,
  num? quality,
]) {
  final completer = Completer<web.Blob?>();
  final callback = ((web.Blob? blob) => completer.complete(blob)).toJS;
  if (quality == null) {
    canvasEl.toBlob(callback, 'image/$format');
  } else {
    canvasEl.toBlob(callback, 'image/$format', quality.toJS);
  }
  return completer.future;
}
