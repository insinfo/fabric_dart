// Runs in the **BROWSER**. Port of tests/controls/linear-gradient/index.ts.
import 'package:fabric_dart/extensions.dart';
import 'package:fabric_dart/fabric_dart.dart';

import '../../app/test.dart';

void setup() {
  beforeAll((canvas) async {
    canvas.setDimensions({'width': 450, 'height': 350});
    canvas.viewportTransform = <double>[0.5, 0, 0, 0.5, 100, 100];

    final rect = Rect({
      'width': 400,
      'height': 250,
      'left': 400,
      'top': 300,
      'flipY': true,
      'fill': Gradient({
        'type': 'linear',
        // gradientTransform: [1, 0, 0, 2, 50, 40], <-- unsupported yet
        'coords': {
          'x1': 20,
          'x2': 380,
          'y1': 20,
          'y2': 230,
        },
        'colorStops': [
          {'offset': 0.2, 'color': 'red'},
          {'offset': 0.4, 'color': 'green'},
          {'offset': 0.6, 'color': 'blue'},
          {'offset': 0.8, 'color': 'yellow'},
        ],
      }),
    });

    final rect2 = Rect({
      'width': 400,
      'height': 250,
      'left': 30,
      'top': 30,
      'flipX': true,
      'fill': Gradient({
        'type': 'linear',
        'gradientUnits': 'percentage',
        'coords': {
          'x1': 0.1,
          'x2': 0.95,
          'y1': 0.95,
          'y2': 0.05,
        },
        'colorStops': [
          {'offset': 0.2, 'color': 'black'},
          {'offset': 0.4, 'color': 'green'},
          {'offset': 0.6, 'color': 'pink'},
          {'offset': 0.8, 'color': 'white'},
        ],
      }),
    });
    rect.controls = {
      ...rect.controls,
      ...createLinearGradientControls(rect.fill as Gradient),
    };

    rect2.controls = {
      ...rect2.controls,
      ...createLinearGradientControls(rect2.fill as Gradient),
    };

    canvas.add([rect, rect2]);
    canvas.setActiveObject(rect);
    return {'rect': rect, 'rect2': rect2};
  });
}
