// Runs in the **BROWSER**. Port of
// tests/selection/multi-selection-by-dragging/index.ts.
import 'package:fabric_dart/fabric_dart.dart';

import '../../app/test.dart';

void setup() {
  beforeAll((canvas) async {
    canvas.setDimensions({'width': 500, 'height': 500});
    ActiveSelection.ownDefaults['originX'] = 'center';
    ActiveSelection.ownDefaults['originY'] = 'center';
    canvas.preserveObjectStacking = true;
    final rect1 = Rect({
      'strokeWidth': 0,
      'width': 150,
      'height': 150,
      'fill': 'green',
    });
    rect1.setPositionByOrigin(Point(250, 250), 'right', 'bottom');

    final rect2 = Rect({
      'strokeWidth': 0,
      'width': 150,
      'height': 150,
      'originX': 'left',
      'originY': 'top',
      'fill': 'yellow',
    });
    rect2.setPositionByOrigin(Point(255, 255), 'left', 'top');

    canvas.add([rect1, rect2]);

    return {'rect1': rect1, 'rect2': rect2};
  });
}
