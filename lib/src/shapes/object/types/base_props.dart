// Port of fabric.js `src/shapes/Object/types/BaseProps.ts`.
//
// PORT NOTE: TS interfaces describing option bags have no runtime meaning.
// In Dart options are `Map<String, dynamic>`; this file documents the keys.

/// TS: `interface BaseProps` (options map).
typedef BaseProps = Map<String, dynamic>;

/// Keys of [BaseProps]: left, top, width, height, originX, originY, angle,
/// flipX, flipY, scaleX, scaleY, skewX, skewY.
const List<String> basePropsKeys = <String>[
  'left',
  'top',
  'width',
  'height',
  'originX',
  'originY',
  'angle',
  'flipX',
  'flipY',
  'scaleX',
  'scaleY',
  'skewX',
  'skewY',
];
