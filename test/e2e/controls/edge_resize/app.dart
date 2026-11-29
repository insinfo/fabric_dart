// Runs in the **BROWSER**. Port of tests/controls/edge-resize/index.ts.
import 'package:fabric_dart/extensions.dart';
import 'package:fabric_dart/fabric_dart.dart';

import '../../app/test.dart';

void setup() {
  beforeAll((canvas) async {
    canvas.setDimensions({'width': 500, 'height': 500});

    final image =
        // PORT NOTE: upstream loads https://fabricjs.com/assets/dragon.jpg; a
        // local copy (test/fixtures/dragon.jpg) keeps the suite offline.
        await FabricImage.fromURL(getFixtureName('dragon.jpg'));

    // Apply edge resize controls
    final edgeControls = createImageResizeControlsWithScaleToCover();
    image.controls.addAll({
      'ml': edgeControls['mle']!,
      'mr': edgeControls['mre']!,
      'mt': edgeControls['mte']!,
      'mb': edgeControls['mbe']!,
    });

    // Set initial crop to test resize within bounds
    image.set({
      'scaleX': 0.4,
      'scaleY': 0.4,
      'cropX': 100,
      'cropY': 100,
      'width': 400,
      'height': 400,
      'cornerStrokeColor': 'blue',
      'cornerColor': 'white',
      'borderColor': 'blue',
      'borderScaleFactor': 2,
      'transparentCorners': false,
    });

    canvas.add([image]);
    canvas.centerObject(image);
    canvas.setActiveObject(image);

    return {'image': image};
  });
}
