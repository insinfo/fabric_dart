// Runs in the **BROWSER**. Port of tests/controls/rendering/index.ts and of the
// closure run by index.spec.ts through `canvasUtil.executeInBrowser`.
import 'package:fabric_dart/extensions.dart';
import 'package:fabric_dart/fabric_dart.dart';

import '../../app/test.dart';

void setup() {
  beforeAll((canvas) {
    installOriginWrapperUpdater();
    return {};
  });

  // spec 'control box rendering': the `data` (data.json / data2.json) is read
  // by the VM and passed as an argument, like the TS closure context.
  registerCanvasCommand('renderControlBoxes', (canvas, args) async {
    final data = args['data'] as Map<String, dynamic>;
    final padding = (args['padding'] as num).toDouble();
    final objectPadding = (args['objectPadding'] as num).toDouble();
    await canvas.loadFromJSON(data);
    canvas.renderAll();
    for (final object in canvas.getObjects()) {
      object.padding = padding;
      object.borderScaleFactor = 3;
      object.transparentCorners = false;
      final color = object.fill as String;
      object.$renderControls(canvas.contextContainer!, {
        'borderColor': color,
        'cornerColor': color,
      });

      if (object is Group) {
        for (final subTarget in object.getObjects()) {
          subTarget.padding = objectPadding;
          subTarget.borderScaleFactor = 3;
          subTarget.transparentCorners = false;
          final color = subTarget.fill as String;
          subTarget.setCoords();
          subTarget.$renderControls(canvas.contextContainer!, {
            'borderColor': color,
            'cornerColor': color,
          });
        }
      }
    }
    return null;
  });
}
