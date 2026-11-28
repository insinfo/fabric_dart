// Port of fabric.js `src/filters/Canvas2dFilterBackend.ts`.

/// Canvas 2D filter backend.
library;

import 'package:web/web.dart' as web;

import 'base_filter.dart';
import 'filter_backend.dart';
import 'typedefs.dart';

class Canvas2dFilterBackend implements FilterBackend {
  /// Experimental. This object is a sort of repository of help layers used to avoid
  /// of recreating them during frequent filtering. If you are previewing a filter with
  /// a slider you probably do not want to create help layers every filter step.
  /// in this object there will be appended some canvases, created once, resized sometimes
  /// cleared never. Clearing is left to the developer.
  @override
  TPipelineResources resources = TPipelineResources();

  /// Apply a set of filters against a source image and draw the filtered output
  /// to the provided destination canvas.
  ///
  /// @param {EnhancedFilter} filters The filter to apply.
  /// @param {HTMLImageElement|HTMLCanvasElement} sourceElement The source to be filtered.
  /// @param {Number} sourceWidth The width of the source input.
  /// @param {Number} sourceHeight The height of the source input.
  /// @param {HTMLCanvasElement} targetCanvas The destination for filtered output to be drawn.
  ///
  /// PORT NOTE: [cacheKey] is accepted (and ignored) so both backends share
  /// the [FilterBackend] signature; JS simply ignores the extra argument
  /// passed by `FabricImage.applyFilters`.
  @override
  T2DPipelineState? applyFilters(
    List<BaseFilter> filters,
    web.CanvasImageSource sourceElement,
    num sourceWidth,
    num sourceHeight,
    web.HTMLCanvasElement targetCanvas, [
    String? cacheKey,
  ]) {
    final width = sourceWidth.toInt();
    final height = sourceHeight.toInt();
    final ctx = targetCanvas.getContext(
      '2d',
      web.CanvasRenderingContext2DSettings(
        willReadFrequently: true,
        desynchronized: true,
      ),
    ) as web.CanvasRenderingContext2D?;
    if (ctx == null) {
      return null;
    }
    ctx.drawImage(sourceElement, 0, 0, width, height);
    final imageData = ctx.getImageData(0, 0, width, height);
    final originalImageData = ctx.getImageData(0, 0, width, height);
    final pipelineState = T2DPipelineState(
      sourceWidth: width,
      sourceHeight: height,
      imageData: imageData,
      originalEl: sourceElement,
      originalImageData: originalImageData,
      canvasEl: targetCanvas,
      ctx: ctx,
      filterBackend: this,
    );
    for (final filter in filters) {
      filter.applyTo(pipelineState);
    }
    final imageDataPostFilter = pipelineState.imageData;
    if (imageDataPostFilter.width != width ||
        imageDataPostFilter.height != height) {
      targetCanvas.width = imageDataPostFilter.width;
      targetCanvas.height = imageDataPostFilter.height;
    }
    ctx.putImageData(imageDataPostFilter, 0, 0);
    return pipelineState;
  }
}
