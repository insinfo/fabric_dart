// Port of fabric.js `src/parser/parseStyleAttribute.ts`.

import 'package:web/web.dart' as web;

import 'parse_style_string.dart';

/// Parses "style" attribute, retuning an object with values
/// @param {SVGElement} element Element to parse
/// @return {Object} Objects with values parsed from style attribute of an element
///
/// PORT NOTE: `getAttribute` always returns a string in the browser, so the
/// `parseStyleObject` branch of the TS code is unreachable and omitted here.
Map<String, dynamic> parseStyleAttribute(web.Element element) {
  final oStyle = <String, dynamic>{};
  final style = element.getAttribute('style');

  if (style == null || style.isEmpty) {
    return oStyle;
  }

  parseStyleString(style, oStyle);

  return oStyle;
}
