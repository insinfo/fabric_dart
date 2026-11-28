// Port of fabric.js `src/filters/FilterBackend.ts`.

import 'package:web/web.dart' as web;

import '../config.dart';
import '../env/index.dart';
import '../util/misc/dom.dart';
import 'base_filter.dart';
import 'canvas2d_filter_backend.dart';
import 'typedefs.dart';
import 'web_gl_filter_backend.dart';

/// TS: `type FilterBackend = WebGLFilterBackend | Canvas2dFilterBackend`.
///
/// PORT NOTE: modelled as the common interface implemented by
/// [WebGLFilterBackend] and [Canvas2dFilterBackend].
abstract interface class FilterBackend {
  TPipelineResources get resources;

  /// Apply a set of filters against a source image and draw the filtered
  /// output to the provided destination canvas.
  /// [cacheKey] is only used by [WebGLFilterBackend].
  TPipelineState? applyFilters(
    List<BaseFilter> filters,
    web.CanvasImageSource source,
    num width,
    num height,
    web.HTMLCanvasElement targetCanvas, [
    String? cacheKey,
  ]);
}

FilterBackend? _filterBackend;

/// Verifies if it is possible to initialize webgl or fallback on a canvas2d filtering backend
FilterBackend initFilterBackend() {
  final webGLProbe = getEnv().WebGLProbe;
  webGLProbe.queryWebGL(createCanvasElement());
  if (config.enableGLFiltering && webGLProbe.isSupported(config.textureSize)) {
    return WebGLFilterBackend({'tileSize': config.textureSize});
  } else {
    return Canvas2dFilterBackend();
  }
}

/// Get the current fabricJS filter backend  or initialize one if not available yet
/// @param [strict] pass `true` to create the backend if it wasn't created yet (default behavior),
/// pass `false` to get the backend ref without mutating it
///
/// PORT NOTE: returns `FilterBackend?` because with `strict == false` the
/// backend may not exist yet (`undefined` in JS).
FilterBackend? getFilterBackend([bool strict = true]) {
  if (_filterBackend == null && strict) {
    _filterBackend = initFilterBackend();
  }
  return _filterBackend;
}

void setFilterBackend(FilterBackend backend) {
  _filterBackend = backend;
}
