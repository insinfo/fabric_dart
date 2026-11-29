// Runs in the **BROWSER**. Port of tests/controls/hit-regions/index.ts and of
// the closure run by index.spec.ts through `canvasUtil.executeInBrowser`.
import 'dart:js_interop';
import 'dart:math' as math;

import 'package:fabric_dart/controls_utils.dart' as controlsUtils;
import 'package:fabric_dart/fabric_dart.dart';

import '../../app/test.dart';

void setup() {
  beforeAll((canvas) {
    canvas.setDimensions({'width': 300, 'height': 325});
    final controls = controlsUtils.createObjectDefaultControls();
    for (final control in controls.values) {
      control.sizeX = 20;
      control.sizeY = 25;
      control.touchSizeX = 30;
      control.touchSizeY = 35;
    }
    final rect = Rect({
      'left': 25,
      'top': 60,
      'width': 75,
      'height': 100,
      'controls': controls,
      'scaleY': 2,
      'fill': 'blue',
      'padding': 10,
    });
    rect.setPositionByOrigin(Point(25, 60), 'left', 'top');
    final group = Group([
      rect
    ], {
      'angle': 30,
      'scaleX': 2,
      'interactive': true,
      'subTargetCheck': true,
    });
    canvas.add([group]);
    canvas.centerObject(group);
    group.setCoords();
    canvas.setActiveObject(rect);
    canvas.renderAll();
    return {'rect': rect, 'group': group};
  });

  // spec: `canvasUtil.executeInBrowser((canvas) => {...})`
  registerCanvasCommand('renderControlHitRegions', (canvas, _) {
    final rect = canvas.getActiveObject()!;
    void render(Point point, String fill) {
      final ctx = canvas.getTopContext();
      ctx.fillStyle = fill.toJS;
      ctx.beginPath();
      ctx.arc(point.x, point.y, 1, 0, math.pi * 2);
      ctx.fill();
    }

    for (var y = 0; y <= canvas.height; y++) {
      for (var x = 0; x < canvas.width; x++) {
        final point = Point(x.toDouble(), y.toDouble());
        if (rect.findControl(point, true) != null) render(point, 'indigo');
        if (rect.findControl(point) != null) render(point, 'magenta');
      }
    }
    return null;
  });
}
