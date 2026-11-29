// Runs in the **BROWSER**. Port of
// tests/issues/7085-limited-to-canvas-size-zoom/index.ts and of the closures
// run by index.spec.ts through `canvasUtil.executeInBrowser`.
import 'package:fabric_dart/fabric_dart.dart';

import '../../app/test.dart';

void setup() {
  beforeAll((canvas) {
    canvas.isDrawingMode = true;
    final brush = PencilBrush(canvas);
    brush.width = 10;
    brush.color = 'red';
    canvas.freeDrawingBrush = brush;
    return null;
  }, {
    'width': 400,
    'height': 400,
    'enableRetinaScaling': false,
    'backgroundColor': 'white',
  });

  // spec `setup`
  registerCanvasCommand('setup', (canvas, args) {
    canvas.remove(canvas.getObjects());
    canvas.clearContext(canvas.contextTop);
    canvas.setZoom((args['zoom'] as num).toDouble());
    canvas.freeDrawingBrush!.limitedToCanvasSize =
        args['limitedToCanvasSize'] as bool;
    canvas.renderAll();
    return null;
  });
}
