// Port of fabric.js `packages/cropping-controls/src/enterCropMode.ts`.
//
// PORT NOTE: Dart event handlers have no `this`; [renderGhostImage] (TS
// `this: FabricImage`) is registered through a closure bound to the image,
// kept to be removed by the exit function. [enterCropMode] has the
// `TEventCallback` signature, so it can be used directly as
// `image.once('mousedblclick', enterCropMode)`.

import '../../observable.dart';
import '../../shapes/image.dart';
import 'cropping_controls.dart';
import 'cropping_handlers.dart';

/// Coordinates the change to image to enter crop mode and returns
/// a function to exit crop mode
/// This is a basic example for demos and your project may need persistent crop state,
/// in that case make your own function.
void enterCropMode(FabricEvent options) {
  final fabricImage = options.target as FabricImage;
  final controls = fabricImage.controls, padding = fabricImage.padding;
  void ghostRenderer(FabricEvent renderOptions) =>
      renderGhostImage(fabricImage, renderOptions);
  fabricImage.padding = 0;
  fabricImage.controls = createImageCroppingControls();
  fabricImage.on('moving', cropPanMoveHandler);
  fabricImage.on('before:render', ghostRenderer);
  fabricImage.setCoords();
  void exitCropMode(FabricEvent _) {
    fabricImage.padding = padding;
    fabricImage.off('moving', cropPanMoveHandler);
    fabricImage.off('before:render', ghostRenderer);
    fabricImage.controls = controls;
    fabricImage.setCoords();
    fabricImage.once('mousedblclick', enterCropMode);
    fabricImage.canvas?.requestRenderAll();
  }

  fabricImage.once('mousedblclick', exitCropMode);
  fabricImage.canvas?.requestRenderAll();
}
