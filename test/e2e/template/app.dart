// Runs in the **BROWSER**. Port of tests/template/index.ts + index.html.
import 'package:fabric_dart/fabric_dart.dart';

import '../app/test.dart';

/// Port of `index.html`: overrides the `body` of the test app as defined in
/// `test/e2e/app/index.html`. Add it only if there is a need to change `body`.
const String html = '<canvas id="canvas" width="800" height="600"></canvas>';

void setup() {
  beforeAll((canvas) {
    final textbox = Textbox('fabric.js test', {
      'width': 200,
      'top': 20,
    });
    canvas.add([textbox]);
    textbox.setPositionByOrigin(Point(0, 20), 'left', 'top');
    canvas.centerObjectH(textbox);

    // the VM side will be able to access the passed objects by their keys
    // make sure to pass unique keys across the entire app
    return {'textbox': textbox};
  });
}
