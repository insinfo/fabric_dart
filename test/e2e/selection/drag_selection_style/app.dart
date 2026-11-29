// Runs in the **BROWSER**. Port of
// tests/selection/drag-selection-style/index.ts and of the closures run by
// index.spec.ts through `canvasUtil.executeInBrowser`.
import 'package:fabric_dart/fabric_dart.dart';

import '../../app/test.dart';

void setup() {
  beforeAll((canvas) {
    canvas.selectionColor = 'transparent';
    canvas.selectionBorderColor = 'red';
    canvas.selectionLineWidth = 4;
    final brush = PencilBrush(canvas);
    brush.color = 'blue';
    brush.width = 6;
    // keep the context line join/cap equal to canvas defaults so only the dash differs
    brush.strokeLineCap = 'butt';
    brush.strokeLineJoin = 'miter';
    canvas.freeDrawingBrush = brush;
    // drop the drawn path so only the drag selection ends up in the screenshot
    canvas.on('path:created', (e) {
      canvas.remove([e['path'] as FabricObject]);
    });
    return null;
  }, {
    'width': 300,
    'height': 300,
    'enableRetinaScaling': false,
    'backgroundColor': 'white',
  });

  // spec `freeDraw`, first executeInBrowser
  registerCanvasCommand('startFreeDrawing', (canvas, args) {
    final dash = args['strokeDashArray'] as List?;
    canvas.freeDrawingBrush!.strokeDashArray =
        dash?.map((e) => (e as num).toDouble()).toList();
    canvas.isDrawingMode = true;
    return null;
  });
  // spec `freeDraw`, second executeInBrowser
  registerCanvasCommand('stopFreeDrawing', (canvas, _) {
    canvas.isDrawingMode = false;
    canvas.renderAll();
    return null;
  });
  // spec 'drag selection keeps its own dash pattern ...'
  registerCanvasCommand('setSelectionDashArray', (canvas, args) {
    canvas.selectionDashArray = [
      for (final e in args['selectionDashArray'] as List) (e as num).toDouble()
    ];
    return null;
  });
}
