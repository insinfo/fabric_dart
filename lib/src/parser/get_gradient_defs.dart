// Port of fabric.js `src/parser/getGradientDefs.ts`.

import 'package:web/web.dart' as web;

import 'get_multiple_nodes.dart';
import 'recursively_parse_gradients_xlink.dart';

const List<String> _tagArray = [
  'linearGradient',
  'radialGradient',
  'svg:linearGradient',
  'svg:radialGradient',
];

/// Parses an SVG document, returning all of the gradient declarations found in it
/// @param {SVGDocument} doc SVG document to parse
/// @return {Object} Gradient definitions; key corresponds to element id, value -- to gradient definition element
Map<String, web.Element> getGradientDefs(web.Document doc) {
  final elList = getMultipleNodes(doc, _tagArray);
  final gradientDefs = <String, web.Element>{};
  var j = elList.length;
  while (j-- > 0) {
    final el = elList[j];
    final href = getGradientHref(el);
    if (href != null && href.isNotEmpty) {
      recursivelyParseGradientsXlink(doc, el);
    }
    final id = el.getAttribute('id');
    if (id != null && id.isNotEmpty) {
      gradientDefs[id] = el;
    }
  }
  return gradientDefs;
}
