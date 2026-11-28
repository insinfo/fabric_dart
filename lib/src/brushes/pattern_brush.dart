// Port of fabric.js `src/brushes/PatternBrush.ts`.

import 'dart:js_interop';
import 'dart:math' as math;

import 'package:web/web.dart' as web;

import '../canvas/canvas.dart';
import '../pattern/pattern.dart';
import '../shapes/path.dart';
import '../util/misc/dom.dart';
import '../util/path/typedefs.dart';
import 'pencil_brush.dart';

class PatternBrush extends PencilBrush {
  web.CanvasImageSource? source;

  PatternBrush(Canvas canvas) : super(canvas);

  web.HTMLCanvasElement getPatternSrc() {
    const dotWidth = 20, dotDistance = 5;
    final patternCanvas = createCanvasElement(),
        patternCtx =
            patternCanvas.getContext('2d') as web.CanvasRenderingContext2D?;

    patternCanvas.width = patternCanvas.height = dotWidth + dotDistance;
    if (patternCtx != null) {
      patternCtx.fillStyle = color.toJS;
      patternCtx.beginPath();
      patternCtx.arc(
        dotWidth / 2,
        dotWidth / 2,
        dotWidth / 2,
        0,
        math.pi * 2,
        false,
      );
      patternCtx.closePath();
      patternCtx.fill();
    }
    return patternCanvas;
  }

  /// Creates "pattern" instance property
  /// @param {CanvasRenderingContext2D} ctx
  web.CanvasPattern? getPattern(web.CanvasRenderingContext2D ctx) {
    return ctx.createPattern(source ?? getPatternSrc(), 'repeat');
  }

  /// Sets brush styles
  /// @param {CanvasRenderingContext2D} ctx
  @override
  void $setBrushStyles(web.CanvasRenderingContext2D ctx) {
    super.$setBrushStyles(ctx);
    final pattern = getPattern(ctx);
    if (pattern != null) ctx.strokeStyle = pattern;
  }

  /// Creates path
  @override
  Path createPath(TSimplePathData pathData) {
    final path = super.createPath(pathData),
        topLeft = path.$getLeftTopCoords().scalarAdd(path.strokeWidth / 2);

    path.stroke = Pattern({
      'source': source ?? getPatternSrc(),
      'offsetX': -topLeft.x,
      'offsetY': -topLeft.y,
    });
    return path;
  }
}
