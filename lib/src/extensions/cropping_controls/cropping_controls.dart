// Port of fabric.js `packages/cropping-controls/src/croppingControls.ts`
// and entry point of the extension (`packages/cropping-controls/src/index.ts`).
//
// PORT NOTE: `croppingControls.ts` maps to this file name, which is also the
// entry point of the extension, so the re-exports of `index.ts` live here.
// The controls sets are returned as `TControlSet` (`Map<String, Control>`),
// TS returns a plain object literal.

import '../../controls/control.dart';
import '../../controls/scale.dart' show scaleCursorStyleHandler;
import '../../event_type_defs.dart';
import '../../point.dart';
import '../../shapes/object/fabric_object.dart';
import '../../shapes/object/interactive_object.dart' show TControlSet;
import '../../typedefs.dart';
import 'control_rendering.dart';
import 'cropping_handlers.dart';

export 'cropping_handlers.dart'
    show
        changeCropY,
        changeCropX,
        changeCropWidth,
        changeCropHeight,
        changeWidthAndScaleToCover,
        changeHeightAndScaleToCover,
        withFlip;
export 'enter_crop_mode.dart' show enterCropMode;

String _cropActionName(
        TPointerEvent eventData, Control control, FabricObject fabricObject) =>
    'crop';

/// Port helper: binds a TS `shouldActivate(this: Control, ...)` function to
/// [control] (the `Control` options only bind `...WithThis` handlers for
/// `actionHandler`, `positionHandler` and `render`).
Control _withShouldActivate(
  Control control,
  bool Function(Control control, String controlKey, FabricObject fabricObject,
          Point pointer, TCornerPoint corner)
      shouldActivate,
) {
  control.shouldActivate = (controlKey, fabricObject, pointer, corner) =>
      shouldActivate(control, controlKey, fabricObject, pointer, corner);
  return control;
}

/// use this function if you want to generate new controls for every instance
TControlSet createImageCroppingControls() => <String, Control>{
      // scaling image
      'tls': Control({
        'x': -0.5,
        'y': -0.5,
        'cursorStyleHandler': scaleCursorStyleHandler,
        'positionHandler': ghostScalePositionHandler,
        'actionHandler': scaleEquallyCropGenerator(-0.5, -0.5),
      }),
      'brs': Control({
        'x': 0.5,
        'y': 0.5,
        'cursorStyleHandler': scaleCursorStyleHandler,
        'positionHandler': ghostScalePositionHandler,
        'actionHandler': scaleEquallyCropGenerator(0.5, 0.5),
      }),
      'trs': Control({
        'x': 0.5,
        'y': -0.5,
        'cursorStyleHandler': scaleCursorStyleHandler,
        'positionHandler': ghostScalePositionHandler,
        'actionHandler': scaleEquallyCropGenerator(0.5, -0.5),
      }),
      'bls': Control({
        'x': -0.5,
        'y': 0.5,
        'cursorStyleHandler': scaleCursorStyleHandler,
        'positionHandler': ghostScalePositionHandler,
        'actionHandler': scaleEquallyCropGenerator(-0.5, 0.5),
      }),
      // cropping image
      'mlc': Control({
        'x': -0.5,
        'y': 0,
        'angle': 90,
        'sizeX': 8,
        'sizeY': 16,
        'render': renderRoundedSegmentControl,
        'cursorStyleHandler': scaleCursorStyleHandler,
        'actionHandler': withFlip(changeCropX, changeCropWidth, 'flipX'),
        'getActionName': _cropActionName,
      }),

      'mrc': Control({
        'x': 0.5,
        'y': 0,
        'angle': 90,
        'sizeX': 8,
        'sizeY': 16,
        'render': renderRoundedSegmentControl,
        'cursorStyleHandler': scaleCursorStyleHandler,
        'actionHandler': withFlip(changeCropWidth, changeCropX, 'flipX'),
        'getActionName': _cropActionName,
      }),

      'mbc': Control({
        'x': 0,
        'y': 0.5,
        'angle': 0,
        'sizeX': 16,
        'sizeY': 8,
        'render': renderRoundedSegmentControl,
        'cursorStyleHandler': scaleCursorStyleHandler,
        'actionHandler': withFlip(changeCropHeight, changeCropY, 'flipY'),
        'getActionName': _cropActionName,
      }),

      'mtc': Control({
        'x': 0,
        'y': -0.5,
        'angle': 0,
        'sizeX': 16,
        'sizeY': 8,
        'render': renderRoundedSegmentControl,
        'cursorStyleHandler': scaleCursorStyleHandler,
        'actionHandler': withFlip(changeCropY, changeCropHeight, 'flipY'),
        'getActionName': _cropActionName,
      }),

      'tlc': _withShouldActivate(
        Control({
          'angle': 0,
          'x': -0.5,
          'y': -0.5,
          'sizeX': 12,
          'sizeY': 8,
          'render': renderCornerControl,
          'cursorStyleHandler': scaleCursorStyleHandler,
          'actionHandler': withCornerFlip(
            changeCropX,
            changeCropWidth,
            changeCropY,
            changeCropHeight,
          ),
          'getActionName': _cropActionName,
        }),
        shouldActivateCorner,
      ),

      'trc': _withShouldActivate(
        Control({
          'angle': 90,
          'x': 0.5,
          'y': -0.5,
          'sizeX': 12,
          'sizeY': 8,
          'render': renderCornerControl,
          'cursorStyleHandler': scaleCursorStyleHandler,
          'actionHandler': withCornerFlip(
            changeCropWidth,
            changeCropX,
            changeCropY,
            changeCropHeight,
          ),
          'getActionName': _cropActionName,
        }),
        shouldActivateCorner,
      ),

      'blc': _withShouldActivate(
        Control({
          'angle': 270,
          'x': -0.5,
          'y': 0.5,
          'sizeX': 12,
          'sizeY': 8,
          'render': renderCornerControl,
          'cursorStyleHandler': scaleCursorStyleHandler,
          'actionHandler': withCornerFlip(
            changeCropX,
            changeCropWidth,
            changeCropHeight,
            changeCropY,
          ),
          'getActionName': _cropActionName,
        }),
        shouldActivateCorner,
      ),

      'brc': _withShouldActivate(
        Control({
          'angle': 180,
          'x': 0.5,
          'y': 0.5,
          'sizeX': 12,
          'sizeY': 8,
          'render': renderCornerControl,
          'cursorStyleHandler': scaleCursorStyleHandler,
          'actionHandler': withCornerFlip(
            changeCropWidth,
            changeCropX,
            changeCropHeight,
            changeCropY,
          ),
          'getActionName': _cropActionName,
        }),
        shouldActivateCorner,
      ),
    };

String _edgeActionName(
        TPointerEvent eventData, Control control, FabricObject fabricObject) =>
    'resizing';

/// resize + fallback scale controls - resize within crop bounds, then uniform scale when bounds reached
TControlSet createImageResizeControlsWithScaleToCover() => <String, Control>{
      'mle': Control({
        'x': -0.5,
        'y': 0,
        'angle': 90,
        'sizeX': 8,
        'sizeY': 16,
        'render': renderRoundedSegmentControl,
        'cursorStyleHandler': scaleCursorStyleHandler,
        'actionHandler': changeWidthAndScaleToCover,
        'getActionName': _edgeActionName,
      }),
      'mre': Control({
        'x': 0.5,
        'y': 0,
        'angle': 90,
        'sizeX': 8,
        'sizeY': 16,
        'render': renderRoundedSegmentControl,
        'cursorStyleHandler': scaleCursorStyleHandler,
        'actionHandler': changeWidthAndScaleToCover,
        'getActionName': _edgeActionName,
      }),
      'mte': Control({
        'x': 0,
        'y': -0.5,
        'angle': 0,
        'sizeX': 16,
        'sizeY': 8,
        'render': renderRoundedSegmentControl,
        'cursorStyleHandler': scaleCursorStyleHandler,
        'actionHandler': changeHeightAndScaleToCover,
        'getActionName': _edgeActionName,
      }),
      'mbe': Control({
        'x': 0,
        'y': 0.5,
        'angle': 0,
        'sizeX': 16,
        'sizeY': 8,
        'render': renderRoundedSegmentControl,
        'cursorStyleHandler': scaleCursorStyleHandler,
        'actionHandler': changeHeightAndScaleToCover,
        'getActionName': _edgeActionName,
      }),
    };
