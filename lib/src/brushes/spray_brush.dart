// Port of fabric.js `src/brushes/SprayBrush.ts`.

import 'dart:js_interop';
import 'dart:math' as math;

import '../canvas/canvas.dart';
import '../constants.dart';
import '../point.dart';
import '../shadow.dart';
import '../shapes/group.dart';
import '../shapes/object/fabric_object.dart';
import '../shapes/rect.dart';
import '../util/internals/get_random_int.dart' show mathRandom;
import 'base_brush.dart';
import 'typedefs.dart';

///
/// @param rects
/// @returns
List<Rect> _getUniqueRects(List<Rect> rects) {
  final uniqueRects = <String, bool>{};
  final uniqueRectsArray = <Rect>[];

  for (var i = 0; i < rects.length; i++) {
    final key = '${rects[i].left},${rects[i].top},${rects[i].width}';
    if (uniqueRects[key] != true) {
      uniqueRects[key] = true;
      uniqueRectsArray.add(rects[i]);
    }
  }

  return uniqueRectsArray;
}

class SprayBrush extends BaseBrush {
  /// Density of a spray (number of dots per chunk)
  /// @type Number
  double density = 20;

  /// Width of spray dots
  /// @type Number
  double dotWidth = 1;

  /// Width variance of spray dots
  /// @type Number
  double dotWidthVariance = 1;

  /// Whether opacity of a dot should be random
  /// @type Boolean
  bool randomOpacity = false;

  /// Whether overlapping dots (rectangles) should be removed (for performance reasons)
  /// @type Boolean
  bool optimizeOverlapping = true;

  List<List<SprayBrushPoint>> sprayChunks = <List<SprayBrushPoint>>[];

  List<SprayBrushPoint> sprayChunk = <SprayBrushPoint>[];

  /// Constructor
  /// @param {Canvas} canvas
  /// @return {SprayBrush} Instance of a spray brush
  SprayBrush(Canvas canvas) : super(canvas) {
    /// Width of a spray
    /// @type Number
    width = 10;
    sprayChunks = <List<SprayBrushPoint>>[];
    sprayChunk = <SprayBrushPoint>[];
  }

  /// Invoked on mouse down
  /// @param {Point} pointer
  @override
  void onMouseDown(Point pointer, [TBrushEventData? ev]) {
    sprayChunks = <List<SprayBrushPoint>>[];
    canvas.clearContext(canvas.contextTop);
    $setShadow();

    addSprayChunk(pointer);
    renderChunck(sprayChunk);
  }

  /// Invoked on mouse move
  /// @param {Point} pointer
  @override
  void onMouseMove(Point pointer, [TBrushEventData? ev]) {
    if (limitedToCanvasSize == true && $isOutSideCanvas(pointer)) {
      return;
    }
    addSprayChunk(pointer);
    renderChunck(sprayChunk);
  }

  /// Invoked on mouse up
  @override
  bool? onMouseUp([TBrushEventData? ev]) {
    final originalRenderOnAddRemove = canvas.renderOnAddRemove;
    canvas.renderOnAddRemove = false;

    final rects = <Rect>[];

    for (var i = 0; i < sprayChunks.length; i++) {
      final sprayChunk = sprayChunks[i];
      for (var j = 0; j < sprayChunk.length; j++) {
        final chunck = sprayChunk[j];
        final rect = Rect({
          'width': chunck.width,
          'height': chunck.width,
          'left': chunck.x + chunck.width / 2,
          'top': chunck.y + chunck.width / 2,
          'originX': CENTER,
          'originY': CENTER,
          'fill': color,
        });
        rects.add(rect);
      }
    }

    final group = Group(
      <FabricObject>[...(optimizeOverlapping ? _getUniqueRects(rects) : rects)],
      {
        'objectCaching': true,
        'subTargetCheck': false,
        'interactive': false,
      },
    );
    if (shadow != null) group.set('shadow', Shadow(shadow));
    canvas.fire('before:path:created', {'path': group});
    canvas.add([group]);
    canvas.fire('path:created', {'path': group});

    canvas.clearContext(canvas.contextTop);
    $resetShadow();
    canvas.renderOnAddRemove = originalRenderOnAddRemove;
    canvas.requestRenderAll();
    return null;
  }

  void renderChunck(List<SprayBrushPoint> sprayChunck) {
    final ctx = canvas.contextTop;
    ctx.fillStyle = color.toJS;

    $saveAndTransform(ctx);

    for (var i = 0; i < sprayChunck.length; i++) {
      final point = sprayChunck[i];
      ctx.globalAlpha = point.opacity;
      ctx.fillRect(point.x, point.y, point.width, point.width);
    }

    ctx.restore();
  }

  /// Render all spray chunks
  @override
  void $render() {
    final ctx = canvas.contextTop;
    ctx.fillStyle = color.toJS;

    $saveAndTransform(ctx);

    for (var i = 0; i < sprayChunks.length; i++) {
      renderChunck(sprayChunks[i]);
    }
    ctx.restore();
  }

  /// @param {Point} pointer
  void addSprayChunk(Point pointer) {
    sprayChunk = <SprayBrushPoint>[];
    final radius = width / 2;

    for (var i = 0; i < density; i++) {
      sprayChunk.add(SprayBrushPoint(
        x: _getRandomInt(pointer.x - radius, pointer.x + radius),
        y: _getRandomInt(pointer.y - radius, pointer.y + radius),
        width: dotWidthVariance != 0 && !dotWidthVariance.isNaN
            ? _getRandomInt(
                // bottom clamp width to 1
                math.max(1, dotWidth - dotWidthVariance),
                dotWidth + dotWidthVariance,
              )
            : dotWidth,
        opacity:
            randomOpacity ? _getRandomInt(0, 100) / 100 : 1,
      ));
    }

    sprayChunks.add(sprayChunk);
  }
}

/// TS `getRandomInt(min, max)` called with non integer bounds (JS numbers).
/// PORT NOTE: `util/internals/get_random_int.dart` only accepts `int`; this
/// local variant keeps the JS semantics (`Math.floor(Math.random() *
/// (max - min + 1)) + min`) and the same replaceable `mathRandom` source.
double _getRandomInt(num min, num max) =>
    (mathRandom() * (max - min + 1)).floorToDouble() + min;
