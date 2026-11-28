// Port of fabric.js `src/brushes/BaseBrush.ts`.

import 'dart:js_interop';

import 'package:web/web.dart' as web;

import '../canvas/canvas.dart';
import '../color/color.dart';
import '../point.dart';
import '../shadow.dart';
import 'typedefs.dart';

/// @see {@link http://fabric5.fabricjs.com/freedrawing|Freedrawing demo}
abstract class BaseBrush {
  /// Color of a brush
  /// @type String
  String color = 'rgb(0, 0, 0)';

  /// Width of a brush, has to be a Number, no string literals
  /// @type Number
  double width = 1;

  /// Shadow object representing shadow of this shape.
  /// <b>Backwards incompatibility note:</b> This property replaces "shadowColor" (String), "shadowOffsetX" (Number),
  /// "shadowOffsetY" (Number) and "shadowBlur" (Number) since v1.2.12
  /// @type Shadow
  Shadow? shadow;

  /// Line endings style of a brush (one of "butt", "round", "square")
  /// @type String
  String strokeLineCap = 'round';

  /// Corner style of a brush (one of "bevel", "round", "miter")
  /// @type String
  String strokeLineJoin = 'round';

  /// Maximum miter length (used for strokeLineJoin = "miter") of a brush's
  /// @type Number
  double strokeMiterLimit = 10;

  /// Stroke Dash Array.
  /// @type Array
  List<double>? strokeDashArray;

  /// When `true`, the free drawing is limited to the whiteboard size. Default to false.
  /// @type Boolean
  /// @default false
  bool limitedToCanvasSize = false;

  /// @todo add type
  Canvas canvas;

  BaseBrush(this.canvas);

  void $render();
  void onMouseDown(Point pointer, TBrushEventData ev);
  void onMouseMove(Point pointer, TBrushEventData ev);

  /// @returns true if brush should continue blocking interaction
  /// (TS: `boolean | void`; `null` stands for `void`).
  bool? onMouseUp(TBrushEventData ev);

  /// Sets brush styles
  /// @private
  /// @param {CanvasRenderingContext2D} ctx
  void $setBrushStyles(web.CanvasRenderingContext2D ctx) {
    ctx.strokeStyle = color.toJS;
    ctx.lineWidth = width;
    ctx.lineCap = strokeLineCap;
    ctx.miterLimit = strokeMiterLimit;
    ctx.lineJoin = strokeLineJoin;
    ctx.setLineDash(
        (strokeDashArray ?? const <double>[]).map((e) => e.toJS).toList().toJS);
  }

  /// Sets the transformation on given context
  /// @param {CanvasRenderingContext2D} ctx context to render on
  /// @private
  void $saveAndTransform(web.CanvasRenderingContext2D ctx) {
    final v = canvas.viewportTransform;
    ctx.save();
    ctx.transform(v[0], v[1], v[2], v[3], v[4], v[5]);
  }

  bool needsFullRender() {
    final color = Color(this.color);
    return color.getAlpha() < 1 || shadow != null;
  }

  /// Sets brush shadow styles
  /// @private
  void $setShadow() {
    final shadow = this.shadow;
    if (shadow == null) {
      return;
    }

    final canvas = this.canvas,
        ctx = canvas.contextTop,
        zoom = canvas.getZoom() * canvas.getRetinaScaling();

    ctx.shadowColor = shadow.color;
    ctx.shadowBlur = shadow.blur * zoom;
    ctx.shadowOffsetX = shadow.offsetX * zoom;
    ctx.shadowOffsetY = shadow.offsetY * zoom;
  }

  /// Removes brush shadow styles
  /// @private
  void $resetShadow() {
    final ctx = canvas.contextTop;

    ctx.shadowColor = '';
    ctx.shadowBlur = ctx.shadowOffsetX = ctx.shadowOffsetY = 0;
  }

  /// Check whether a scene point is outside the visible canvas boundaries
  /// @param {Point} pointer
  /// @private
  bool $isOutSideCanvas(Point pointer) {
    final p = pointer.transform(canvas.viewportTransform);
    final x = p.x, y = p.y;
    return x < 0 || x > canvas.getWidth() || y < 0 || y > canvas.getHeight();
  }
}
