// Port of fabric.js `src/parser/constants.ts`.

import 'get_svg_regex.dart';
import '../constants.dart' show LEFT, TOP;
import '../shapes/text/constants.dart'
    show TEXT_DECORATION_COLOR, TEXT_DECORATION_THICKNESS;

// matches, e.g.: +14.56e-12, etc.
const String reNum = r'[-+]?(?:\d*\.\d+|\d+\.?)(?:[eE][-+]?\d+)?';
const String viewportSeparator = r'(?:\s*,?\s+|\s*,\s*)';

const String svgNS = 'http://www.w3.org/2000/svg';

final RegExp reFontDeclaration = RegExp(
  r'(normal|italic)?\s*(normal|small-caps)?\s*'
  r'(normal|bold|bolder|lighter|100|200|300|400|500|600|700|800|900)?\s*('
  '$reNum'
  r'(?:px|cm|mm|em|pt|pc|in)*)(?:\/(normal|'
  '$reNum'
  r'))?\s+(.*)',
);

const List<String> svgValidTagNames = [
  'path',
  'circle',
  'polygon',
  'polyline',
  'ellipse',
  'rect',
  'line',
  'image',
  'text',
];

const List<String> svgViewBoxElements = [
  'symbol',
  'image',
  'marker',
  'pattern',
  'view',
  'svg',
];

const List<String> svgInvalidAncestors = [
  'pattern',
  'defs',
  'symbol',
  'metadata',
  'clipPath',
  'mask',
  'desc',
];

const List<String> svgValidParents = [
  'symbol',
  'g',
  'a',
  'svg',
  'clipPath',
  'defs',
];

const Map<String, String> attributesMap = {
  'cx': LEFT,
  'x': LEFT,
  'r': 'radius',
  'cy': TOP,
  'y': TOP,
  'display': 'visible',
  'visibility': 'visible',
  'transform': 'transformMatrix',
  'fill-opacity': 'fillOpacity',
  'fill-rule': 'fillRule',
  'font-family': 'fontFamily',
  'font-size': 'fontSize',
  'font-style': 'fontStyle',
  'font-weight': 'fontWeight',
  'letter-spacing': 'charSpacing',
  'paint-order': 'paintFirst',
  'stroke-dasharray': 'strokeDashArray',
  'stroke-dashoffset': 'strokeDashOffset',
  'stroke-linecap': 'strokeLineCap',
  'stroke-linejoin': 'strokeLineJoin',
  'stroke-miterlimit': 'strokeMiterLimit',
  'stroke-opacity': 'strokeOpacity',
  'stroke-width': 'strokeWidth',
  'text-decoration': 'textDecoration',
  'text-anchor': 'textAnchor',
  'opacity': 'opacity',
  'clip-path': 'clipPath',
  'clip-rule': 'clipRule',
  'vector-effect': 'strokeUniform',
  'image-rendering': 'imageSmoothing',
  'text-decoration-thickness': TEXT_DECORATION_THICKNESS,
  'text-decoration-color': TEXT_DECORATION_COLOR,
};

const String fSize = 'font-size';
const String cPath = 'clip-path';

final RegExp svgValidTagNamesRegEx = getSvgRegex(svgValidTagNames);

final RegExp svgViewBoxElementsRegEx = getSvgRegex(svgViewBoxElements);

final RegExp svgValidParentsRegEx = getSvgRegex(svgValidParents);

// http://www.w3.org/TR/SVG/coords.html#ViewBoxAttribute

final RegExp reViewBoxAttrValue = RegExp(
  r'^\s*('
  '$reNum'
  ')$viewportSeparator('
  '$reNum'
  ')$viewportSeparator('
  '$reNum'
  ')$viewportSeparator('
  '$reNum'
  r')\s*$',
);
