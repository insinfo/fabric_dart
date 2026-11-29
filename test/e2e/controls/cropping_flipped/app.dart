// Runs in the **BROWSER**. Port of tests/controls/cropping-flipped/index.ts.
import 'package:fabric_dart/extensions.dart';
import 'package:fabric_dart/fabric_dart.dart';

import '../../app/test.dart';

void setup() {
  beforeAll((canvas) async {
    canvas.setDimensions({'width': 900, 'height': 700});

    final image =
        // PORT NOTE: upstream loads https://fabricjs.com/assets/dragon.jpg; a
        // local copy (test/fixtures/dragon.jpg) keeps the suite offline.
        await FabricImage.fromURL(getFixtureName('dragon.jpg'));

    // Remove original controls and apply cropping controls
    image.once('mousedblclick', enterCropMode);

    // Set some initial crop to demonstrate the controls
    image.set({
      'scaleX': 0.3,
      'scaleY': 0.3,
      'angle': 10,
      'cropX': 90,
      'cropY': 150,
      'width': 600,
      'flipX': true,
      'height': 600,
      'cornerStrokeColor': 'blue',
      'cornerColor': 'white',
      'borderScaleFactor': 2,
      'transparentCorners': false,
      'cornerStyle': 'circle',
    });

    canvas.add([image]);
    canvas.centerObject(image);
    canvas.setActiveObject(image);

    return {'image': image};
  });
}
