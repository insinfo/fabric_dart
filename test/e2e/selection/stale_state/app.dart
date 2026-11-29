// Runs in the **BROWSER**. Port of tests/selection/stale-state/index.ts and
// of the closure run by index.spec.ts through `canvasUtil.executeInBrowser`.
import 'package:fabric_dart/fabric_dart.dart';

import '../../app/test.dart';

void setup() {
  beforeAll((canvas) {
    final centerPoint = canvas.getCenterPoint();
    final rect1 = Rect({
      'width': 75,
      'height': 75,
      'top': centerPoint.y - 75,
      'left': centerPoint.x - 75,
      'originX': 'center',
      'originY': 'center',
    });
    final rect2 = Rect({
      'width': 75,
      'height': 75,
      'top': centerPoint.y + 75,
      'left': centerPoint.x + 75,
      'originX': 'center',
      'originY': 'center',
    });
    canvas.add([rect1, rect2]);
    return {'rect1': rect1, 'rect2': rect2};
  }, {'enableRetinaScaling': false});

  // spec step 'replace selection'
  registerCanvasCommand('replaceSelection', (canvas, _) {
    canvas.setActiveObject(ActiveSelection(canvas.getActiveObjects()));
    return null;
  });
}
