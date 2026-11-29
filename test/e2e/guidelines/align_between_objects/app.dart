// Runs in the **BROWSER**. Port of
// tests/guidelines/align-between-objects/index.ts.
import 'package:fabric_dart/extensions.dart';
import 'package:fabric_dart/fabric_dart.dart';

import '../../app/test.dart';

void setup() {
  beforeAll((canvas) async {
    canvas.setDimensions({'width': 400, 'height': 150});
    final rect1 = Rect({
      'strokeWidth': 0,
      'left': 30,
      'top': 30,
      'width': 50,
      'height': 50,
      'fill': 'green',
    });

    final rect2 = Rect({
      'strokeWidth': 0,
      'left': 200,
      'top': 30,
      'width': 60,
      'height': 60,
      'fill': 'yellow',
    });

    AligningGuidelines(
      canvas,
      AligningLineConfig(width: 2, margin: 60),
    );

    canvas.add([rect1, rect2]);

    return {'rect1': rect1, 'rect2': rect2};
  });
}
