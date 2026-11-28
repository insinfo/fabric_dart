// Port of fabric.js `src/parser/parseAttributes.ts`.

import 'package:web/web.dart' as web;

import '../constants.dart' show DEFAULT_SVG_FONT_SIZE;
import '../util/misc/svg_parsing.dart' show parseUnit;
import 'constants.dart' show cPath, fSize, svgValidParentsRegEx;
import 'get_global_styles_for_element.dart';
import 'js_compat.dart';
import 'normalize_attr.dart';
import 'normalize_value.dart';
import 'parse_font_declaration.dart';
import 'parse_style_attribute.dart';
import 'set_stroke_fill_opacity.dart';
import 'typedefs.dart';

/// Returns an object of attributes' name/value, given element and an array of attribute names;
/// Parses parent "g" nodes recursively upwards.
/// @param {SVGElement | HTMLElement} element Element to parse
/// @param {Array} attributes Array of attributes to parse
/// @return {Object} object containing parsed attributes' names/values
Map<String, dynamic> parseAttributes(
  web.Element? element,
  List<String> attributes, [
  CSSRules? cssRules,
]) {
  if (element == null) {
    return {};
  }

  var parentAttributes = <String, dynamic>{};
  double? fontSize;
  var parentFontSize = DEFAULT_SVG_FONT_SIZE;

  // if there's a parent container (`g` or `a` or `symbol` node), parse its attributes recursively upwards
  if (element.parentNode != null &&
      svgValidParentsRegEx.hasMatch(element.parentNode!.nodeName)) {
    parentAttributes = parseAttributes(
      element.parentElement,
      attributes,
      cssRules,
    );
    if (jsTruthy(parentAttributes['fontSize'])) {
      fontSize =
          parentFontSize = parseUnit(jsToString(parentAttributes['fontSize']));
    }
  }

  final ownAttributes = <String, dynamic>{
    ...attributes.fold<Map<String, dynamic>>({}, (memo, attr) {
      final value = element.getAttribute(attr);
      if (value != null && value.isNotEmpty) {
        memo[attr] = value;
      }
      return memo;
    }),
    // add values parsed from style, which take precedence over attributes
    // (see: http://www.w3.org/TR/SVG/styling.html#UsingPresentationAttributes)
    ...getGlobalStylesForElement(element, cssRules),
    ...parseStyleAttribute(element),
  };

  if (jsTruthy(ownAttributes[cPath])) {
    element.setAttribute(cPath, ownAttributes[cPath].toString());
  }
  if (jsTruthy(ownAttributes[fSize])) {
    // looks like the minimum should be 9px when dealing with ems. this is what looks like in browsers.
    fontSize = parseUnit(ownAttributes[fSize].toString(), parentFontSize);
    ownAttributes[fSize] = jsNumToString(fontSize);
  }

  // this should have its own complex type
  final normalizedStyle = <String, dynamic>{};
  for (final attr in ownAttributes.keys) {
    final normalizedAttr = normalizeAttr(attr);
    final normalizedValue = normalizeValue(
      normalizedAttr,
      ownAttributes[attr],
      parentAttributes,
      fontSize,
    );
    normalizedStyle[normalizedAttr] = normalizedValue;
  }
  if (jsTruthy(normalizedStyle['font'])) {
    parseFontDeclaration(normalizedStyle['font'] as String, normalizedStyle);
  }
  final mergedAttrs = {...parentAttributes, ...normalizedStyle};
  return svgValidParentsRegEx.hasMatch(element.nodeName)
      ? mergedAttrs
      : setStrokeFillOpacity(mergedAttrs);
}
