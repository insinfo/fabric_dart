// Runs in the **BROWSER**. Port of tests/controls/polygon-controls/index.ts and
// of the closure run by index.spec.ts through `starUtil.executeInBrowser`.
import 'package:fabric_dart/controls_utils.dart' as controls_utils;
import 'package:fabric_dart/fabric_dart.dart';

import '../../app/test.dart';

void setup() {
  beforeAll((canvas) {
    final starPoints = <XY>[
      Point(100, 0),
      Point(200, 60),
      Point(140, 190),
      Point(60, 190),
      Point(0, 60),
    ];

    // Create the star polygon
    final star = Polygon(starPoints, {
      'fill': 'yellow',
      'stroke': 'black',
      'strokeLineJoin': 'round',
      'strokeWidth': 10,
    });
    star.setPositionByOrigin(Point(100, 100), 'left', 'top');

    star.controls = controls_utils.createPolyControls(5);

    canvas.add([star]);

    canvas.setActiveObject(star);

    return {'star': star};
  });

  // spec: `exact && starUtil.executeInBrowser((object) => {...})`
  registerObjectCommand('setExactBoundingBox', (object, _) {
    final star = object as Polygon;
    star.strokeLineJoin = 'miter';
    star.strokeWidth = 30;
    star.exactBoundingBox = true;
    star.setDimensions();
    star.set('dirty', true);
    star.canvas!.renderAll();
    return null;
  });
}
