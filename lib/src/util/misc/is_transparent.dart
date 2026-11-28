// Port of fabric.js `src/util/misc/isTransparent.ts`.

import 'dart:js_interop';

import 'package:web/web.dart' as web;

import '../internals/js_compat.dart';

/// Returns true if context has transparent pixel
/// at specified location (taking tolerance into account)
/// @param {CanvasRenderingContext2D} ctx context
/// @param {Number} x x coordinate in canvasElementCoordinate, not fabric space. integer
/// @param {Number} y y coordinate in canvasElementCoordinate, not fabric space. integer
/// @param {Number} tolerance Tolerance pixels around the point, not alpha tolerance, integer
/// @return {boolean} true if transparent
bool isTransparent(
  web.CanvasRenderingContext2D ctx,
  num x,
  num y,
  num tolerance,
) {
  final t = jsRound(tolerance).toInt();
  final size = t * 2 + 1;
  final data = ctx
      .getImageData((x - t).toInt(), (y - t).toInt(), size, size)
      .data
      .toDart;

  // Split image data - for tolerance > 1, pixelDataSize = 4;
  for (var i = 3; i < data.length; i += 4) {
    final alphaChannel = data[i];
    if (alphaChannel > 0) {
      return false;
    }
  }
  return true;
}
