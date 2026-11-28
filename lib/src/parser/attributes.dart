// Port of fabric.js `src/parser/attributes.ts`.

import '../constants.dart' show FILL, STROKE;

/// Attributes parsed from all SVG elements
/// @type array
const List<String> SHARED_ATTRIBUTES = [
  'display',
  'transform',
  FILL,
  'fill-opacity',
  'fill-rule',
  'opacity',
  STROKE,
  'stroke-dasharray',
  'stroke-linecap',
  'stroke-dashoffset',
  'stroke-linejoin',
  'stroke-miterlimit',
  'stroke-opacity',
  'stroke-width',
  'id',
  'paint-order',
  'vector-effect',
  'instantiated_by_use',
  'clip-path',
];
