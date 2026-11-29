// Port of fabric.js `src/controls/commonControls.ts`.

import '../constants.dart';
import 'change_width.dart';
import 'control.dart';
import 'rotate.dart';
import 'scale.dart';
import 'scale_skew.dart';

// PORT NOTE (perf): the controls are built with field cascades instead of
// `Control({...})` (TS `Object.assign(this, options)`): same values, without
// the options map and the dynamic `setProperty` dispatch per key.

// use this function if you want to generate new controls for every instance
Map<String, Control> createObjectDefaultControls() => {
      'ml': Control()
        ..x = -0.5
        ..y = 0
        ..cursorStyleHandler = scaleSkewCursorStyleHandler
        ..actionHandler = scalingXOrSkewingY
        ..getActionName = scaleOrSkewActionName,
      'mr': Control()
        ..x = 0.5
        ..y = 0
        ..cursorStyleHandler = scaleSkewCursorStyleHandler
        ..actionHandler = scalingXOrSkewingY
        ..getActionName = scaleOrSkewActionName,
      'mb': Control()
        ..x = 0
        ..y = 0.5
        ..cursorStyleHandler = scaleSkewCursorStyleHandler
        ..actionHandler = scalingYOrSkewingX
        ..getActionName = scaleOrSkewActionName,
      'mt': Control()
        ..x = 0
        ..y = -0.5
        ..cursorStyleHandler = scaleSkewCursorStyleHandler
        ..actionHandler = scalingYOrSkewingX
        ..getActionName = scaleOrSkewActionName,
      'tl': Control()
        ..x = -0.5
        ..y = -0.5
        ..cursorStyleHandler = scaleCursorStyleHandler
        ..actionHandler = scalingEqually,
      'tr': Control()
        ..x = 0.5
        ..y = -0.5
        ..cursorStyleHandler = scaleCursorStyleHandler
        ..actionHandler = scalingEqually,
      'bl': Control()
        ..x = -0.5
        ..y = 0.5
        ..cursorStyleHandler = scaleCursorStyleHandler
        ..actionHandler = scalingEqually,
      'br': Control()
        ..x = 0.5
        ..y = 0.5
        ..cursorStyleHandler = scaleCursorStyleHandler
        ..actionHandler = scalingEqually,
      'mtr': Control()
        ..x = 0
        ..y = -0.5
        ..actionHandler = rotationWithSnapping
        ..cursorStyleHandler = rotationStyleHandler
        ..offsetY = -40
        ..withConnection = true
        ..actionName = ROTATE,
    };

Map<String, Control> createResizeControls() => {
      'mr': Control()
        ..x = 0.5
        ..y = 0
        ..actionHandler = changeWidth
        ..cursorStyleHandler = resizeCursorStyleHandler
        ..actionName = RESIZING,
      'ml': Control()
        ..x = -0.5
        ..y = 0
        ..actionHandler = changeWidth
        ..cursorStyleHandler = resizeCursorStyleHandler
        ..actionName = RESIZING,
    };

Map<String, Control> createTextboxDefaultControls() => {
      ...createObjectDefaultControls(),
      ...createResizeControls(),
    };
