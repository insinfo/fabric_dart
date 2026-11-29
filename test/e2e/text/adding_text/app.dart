// Runs in the **BROWSER**. Port of tests/text/adding-text/index.ts and of the
// closures run by index.spec.ts through `textBoxutil.executeInBrowser`.
import 'package:fabric_dart/fabric_dart.dart';
import 'package:fabric_dart/util.dart' as util;

import '../../app/test.dart';

void setup() {
  beforeAll((canvas) {
    const textValue = 'fabric.js sandbox\nawesome textbox item long long long';
    final text = Textbox(textValue, {
      'objectCaching': false,
      'splitByGrapheme': true,
      'fontSize': 48,
      'width': 210,
      'top': 0,
      'styles': util.stylesFromArray([
        {
          'style': {'fontWeight': 'bold', 'fontSize': 64},
          'start': 0,
          'end': 9,
        },
        {
          'style': {'fill': 'blue'},
          'start': 19,
          'end': 26,
        },
        {
          'style': {'fill': 'red'},
          'start': 26,
          'end': 32,
        },
        {
          'style': {'fill': 'green'},
          'start': 33,
          'end': 34,
        },
        {
          'style': {'fill': 'yellow'},
          'start': 35,
          'end': 36,
        },
      ], textValue),
    });
    text.setPositionByOrigin(Point(0, 0), 'left', 'top');
    canvas.add([text]);
    return {'text': text};
  }, {'width': 250, 'height': 600});

  // spec step 'initial render', first executeInBrowser
  registerObjectCommand('setSplitByGrapheme', (object, args) {
    final textbox = object as Textbox;
    textbox.splitByGrapheme = args['splitByGrapheme'] as bool;
    textbox.set('dirty', true);
    textbox.initDimensions();
    textbox.canvas!.renderAll();
    return null;
  });
  // the repeated executeInBrowser of every step
  registerObjectCommand('positionAtOrigin', (object, _) {
    final textbox = object as Textbox;
    textbox.setPositionByOrigin(Point(0, 0), 'left', 'top');
    textbox.canvas!.renderAll();
    return null;
  });
}
