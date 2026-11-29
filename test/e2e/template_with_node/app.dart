// Runs in the **BROWSER**. Port of tests/template-with-node/index.ts and
// common.ts (`render`).
//
// PORT NOTE: upstream `common.ts` runs both in the browser and in node
// (node-canvas, `createNodeSnapshot`); Dart has no node target, so only the
// browser part exists.
import 'package:fabric_dart/fabric_dart.dart';

import '../app/test.dart';

/// TS `common.ts` `render(canvas, fabric)`.
void render(StaticCanvas canvas) {
  canvas.setDimensions({'width': 200, 'height': 70});
  final textbox = Textbox('fabric.js test', {
    'width': 200,
    'top': 20,
  });
  textbox.setPositionByOrigin(Point(0, 20), 'left', 'top');
  canvas.add([textbox]);
  canvas.centerObjectH(textbox);
  canvas.renderAll();
}

void setup() {
  beforeAll((canvas) {
    render(canvas);
    return null;
  }, {'enableRetinaScaling': false});
}
