// Runs in the **BROWSER**. Port of tests/controls/viewport-rotation/index.ts
// and of the closures run by index.spec.ts through `canvasUtil.executeInBrowser`.
import 'dart:math' as math;

import 'package:fabric_dart/fabric_dart.dart';

import '../../app/test.dart';

void _renderRotatedControls(Canvas canvas, TMat2D vpt) {
  canvas.viewportTransform = vpt;
  canvas.calcViewportBoundaries();
  canvas.renderAll();

  /* Recompute oCoords against the rotated viewport, then render the
  selection borders and corner handles on top of the lower canvas */
  final rect = canvas.getObjects().first;
  rect.setCoords();
  rect.$renderControls(canvas.contextContainer!, {
    'borderColor': 'rgb(255, 0, 0)',
    'cornerColor': 'rgb(255, 0, 0)',
  });
}

void setup() {
  beforeAll((canvas) {
    final rect = Rect({
      'left': 200,
      'top': 150,
      'width': 200,
      'height': 120,
      'fill': 'rgb(120, 170, 220)',
      'borderColor': 'rgb(255, 0, 0)',
      'cornerColor': 'rgb(255, 0, 0)',
      'transparentCorners': false,
    });
    canvas.add([rect]);
    return {'rect': rect};
  });

  // spec 'controls follow the object under a rotated viewport transform'
  registerCanvasCommand('rotateViewport', (canvas, _) {
    /* Rotate the viewport 45 degrees around the origin without triggering
    the rAF re-render queued by setViewportTransform — that re-render fires
    after the executeInBrowser callback resolves and would erase the
    controls drawn below before playwright takes the screenshot */
    const cos = math.sqrt1_2;
    const sin = math.sqrt1_2;
    _renderRotatedControls(canvas, <double>[cos, sin, -sin, cos, 200, 0]);
    return null;
  });

  // spec 'controls follow the object under a rotated non-uniform viewport scale'
  registerCanvasCommand('rotateNonUniformViewport', (canvas, _) {
    /* 45° rotation with scaleX=2, scaleY=3 — the combination that was broken:
       pure non-uniform scale (no rotation) already worked pre-PR via vpt[0]/vpt[3].
       Translation chosen to keep the object center (200, 150) at screen (400, 300). */
    const cos = math.sqrt1_2;
    const sin = math.sqrt1_2;
    const tx = 400 - 2 * cos * 200 + 3 * sin * 150;
    const ty = 300 - 2 * sin * 200 - 3 * cos * 150;
    _renderRotatedControls(
        canvas, <double>[2 * cos, 2 * sin, -3 * sin, 3 * cos, tx, ty]);
    return null;
  });
}
