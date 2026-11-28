// Port of fabric.js `src/canvas/StaticCanvasOptions.ts`.
//
// The TS interfaces (`CanvasDrawableOptions`, `CanvasRenderingOptions`,
// `CanvasExportOptions`, `StaticCanvasOptions`) only describe the shape of the
// options object. In Dart options are plain `Map<String, dynamic>` (see
// doc/PORTING_GUIDE.md §5) and the properties are declared as fields of
// `StaticCanvas`. Only the defaults are ported here.

import '../constants.dart';

/// TS: `export const staticCanvasDefaults: TOptions<StaticCanvasOptions>`
///
/// Mutable on purpose (like in TS); `viewportTransform` is copied by the
/// canvas constructor so the identity matrix here is never shared.
final Map<String, dynamic> staticCanvasDefaults = <String, dynamic>{
  'backgroundVpt': true,
  'backgroundColor': '',
  'overlayVpt': true,
  'overlayColor': '',

  'includeDefaultValues': true,
  'svgViewportTransformation': true,

  'renderOnAddRemove': true,
  'skipOffscreen': true,
  'enableRetinaScaling': true,
  'imageSmoothingEnabled': true,

  /**
   * @todo move to Canvas
   */
  'controlsAboveOverlay': false,
  /**
   * @todo move to Canvas
   */
  'allowTouchScrolling': false,

  'viewportTransform': <double>[...iMatrix],
  'patternQuality': 'best',
};
