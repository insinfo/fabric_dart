// Runs in the **BROWSER**. Port of
// tests/selection/selection-hit-region/index.ts and of the closures run by
// index.spec.ts through `canvasUtil.executeInBrowser`.
import 'dart:js_interop';

import 'package:fabric_dart/fabric_dart.dart';
import 'package:fabric_dart/util.dart' as util;

import '../../app/test.dart';

void setup() {
  beforeAll((canvas) {
    canvas.setDimensions({'width': 500, 'height': 500});

    final rect = Rect({
      'width': 200,
      'height': 200,
      'padding': 30,
      'left': 40,
      'top': 50,
      'fill': 'green',
      'opacity': 0.5,
    });
    rect.setPositionByOrigin(Point(40, 50), 'left', 'top');

    final rect2 = Rect({
      'width': 200,
      'angle': 10,
      'top': 60,
      'left': 250,
      'height': 200,
      'padding': 6,
      'fill': 'blue',
      'opacity': 0.5,
    });
    rect2.setPositionByOrigin(Point(250, 60), 'left', 'top');

    final rect3 = Rect({
      'width': 200,
      'angle': 45,
      'left': 60,
      'top': 260,
      'height': 200,
      'padding': 0,
      'fill': 'purple',
      'opacity': 0.5,
    });
    rect3.setPositionByOrigin(Point(60, 260), 'left', 'top');

    final group = Group([
      rect,
      rect2,
      rect3
    ], {
      'subTargetCheck': true,
    });
    canvas.add([group]);

    return {'group': group, 'rect': rect, 'rect2': rect2, 'rect3': rect3};
  });

  // spec: first executeInBrowser (`globalThis.renderRectsPadding`)
  void renderRectsPadding(Canvas canvas, List<FabricObject> rects) {
    void render(double x, double y, String fill) {
      final ctx = canvas.getTopContext();
      ctx.fillStyle = fill.toJS;
      ctx.globalAlpha = 0.5;
      ctx.beginPath();
      ctx.fillRect(x, y, 1, 1);
      ctx.fill();
    }

    for (var y = 0; y <= canvas.height; y += 2) {
      for (var x = 0; x < canvas.width; x += 2) {
        for (final rect in rects) {
          final p = Point(x.toDouble(), y.toDouble());
          final pt =
              p.transform(util.invertTransform(canvas.viewportTransform));
          if (canvas.$checkTarget(rect, pt)) {
            render(x.toDouble(), y.toDouble(), rect.fill as String);
          }
          // TS `rects.some(cb)` with a callback returning undefined: visits
          // every rect
        }
      }
    }
  }

  Group groupOf(Canvas canvas) => canvas.getObjects()[0] as Group;

  registerCanvasCommand('renderGroupPadding', (canvas, _) {
    final group = groupOf(canvas);
    final rects = group.getObjects();
    renderRectsPadding(canvas, rects);
    return null;
  });
  registerCanvasCommand('renderTransformedGroupPadding', (canvas, _) {
    final group = groupOf(canvas);
    final rects = group.getObjects();
    group.scaleX = 0.5;
    group.scaleY = 0.5;
    group.rotate(45);
    canvas.centerObject(group);
    canvas.contextTopDirty = true;
    canvas.renderAll();
    renderRectsPadding(canvas, rects);
    return null;
  });
  registerCanvasCommand('renderZoomedTransformedGroupPadding', (canvas, _) {
    final group = groupOf(canvas);
    final rects = group.getObjects();
    canvas.setZoom(2);
    canvas.viewportCenterObject(group);
    canvas.contextTopDirty = true;
    canvas.renderAll();
    renderRectsPadding(canvas, rects);
    return null;
  });
}
