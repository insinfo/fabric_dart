// Port of fabric.js `src/filters/index.ts`.
//
// PORT NOTE: `export * as filters from './filters'` has no Dart equivalent
// (a library cannot re-export another one under a prefix). The filter
// classes live in `filters.dart`, which users import with a prefix:
// `import 'package:fabric_dart/src/filters/filters.dart' as filters;`.

export 'canvas2d_filter_backend.dart' show Canvas2dFilterBackend;
export 'filter_backend.dart'
    show FilterBackend, getFilterBackend, initFilterBackend, setFilterBackend;
export 'typedefs.dart';
export 'utils.dart' show isPutImageFaster, isWebGLPipelineState;
export 'web_gl_filter_backend.dart' show TGPUInfo, WebGLFilterBackend;
