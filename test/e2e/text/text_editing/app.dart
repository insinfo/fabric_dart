// Runs in the **BROWSER**. Port of tests/text/text-editing/index.ts.
import 'package:fabric_dart/fabric_dart.dart';

import '../../app/test.dart';

void setup() {
  beforeAll((canvas) {
    final textbox = Textbox('initial text', {'width': 200});
    textbox.positionByLeftTop(Point(50, 0));
    canvas.add([textbox]);
    return {'textbox': textbox};
  });
}
