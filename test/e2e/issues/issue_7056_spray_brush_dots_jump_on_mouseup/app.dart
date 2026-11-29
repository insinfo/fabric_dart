// Runs in the **BROWSER**. Port of
// tests/issues/7056-spray-brush-dots-jump-on-mouseup/index.ts.
import 'package:fabric_dart/fabric_dart.dart';

import '../../app/test.dart';

void setup() {
  beforeAll((canvas) {
    canvas.isDrawingMode = true;
    final brush = SprayBrush(canvas);
    brush.color = 'black';
    brush.width = 40;
    brush.dotWidth = 20;
    brush.density = 4;
    brush.dotWidthVariance = 0;
    brush.randomOpacity = false;
    canvas.freeDrawingBrush = brush;
    canvas.on('before:path:created', (e) {
      final path = e['path'] as FabricObject;
      path.objectCaching = false;
      (path as Group).forEachObject((rect, _, __) {
        rect.objectCaching = false;
      });
    });
    return null;
  }, {
    'width': 300,
    'height': 300,
    'enableRetinaScaling': false,
    'backgroundColor': 'white',
  });
}
