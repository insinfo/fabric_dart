// Port of fabric.js `src/util/internals/applyCanvasTransform.ts`.

import 'dart:js_interop';

import 'package:web/web.dart' as web;

import '../../canvas/static_canvas.dart';

/// Set the transform of the passed context to the same of a specific Canvas or StaticCanvas.
/// setTransform is used since this utility will RESET the ctx transform to the basic value
/// of retina scaling and viewport transform
/// It is not meant to be added to other transforms, it is used internally to prepare canvases to draw
/// @param ctx
/// @param canvas
void applyCanvasTransform(
    web.CanvasRenderingContext2D ctx, StaticCanvas canvas) {
  final scale = canvas.getRetinaScaling();
  ctx.setTransform(scale.toJS, 0, 0, scale, 0, 0);
  final v = canvas.viewportTransform;
  ctx.transform(v[0], v[1], v[2], v[3], v[4], v[5]);
}
