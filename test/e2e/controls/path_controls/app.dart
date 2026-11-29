// Runs in the **BROWSER**. Port of tests/controls/path-controls/index.ts.
import 'package:fabric_dart/controls_utils.dart' as controlsUtils;
import 'package:fabric_dart/fabric_dart.dart';

import '../../app/test.dart';

void setup() {
  beforeAll((canvas) {
    const path =
        'M 50 50 L 150 50 C 150 100, 50 100, 50 150 Q 100 200, 150 150 Z';

    // Create the star polygon
    final testPath = Path(path, {
      'left': 100,
      'top': 100,
      'fill': 'yellow',
      'stroke': 'black',
      'strokeLineJoin': 'round',
      'strokeWidth': 3,
      'scaleX': 3,
      'scaleY': 3,
    });

    testPath.controls = controlsUtils.createPathControls(testPath, {
      'controlPointStyle': {
        'controlFill': 'blue',
      },
      'pointStyle': {
        'controlFill': 'red',
      },
    });

    canvas.add([testPath]);
    testPath.setPositionByOrigin(Point(100, 100), 'left', 'top');
    canvas.setActiveObject(testPath);

    return {'testPath': testPath};
  });
}
