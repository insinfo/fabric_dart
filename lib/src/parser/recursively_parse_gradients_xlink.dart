// Port of fabric.js `src/parser/recursivelyParseGradientsXlink.ts`.

import 'package:web/web.dart' as web;

const List<String> _gradientsAttrs = [
  'gradientTransform',
  'x1',
  'x2',
  'y1',
  'y2',
  'gradientUnits',
  'cx',
  'cy',
  'r',
  'fx',
  'fy',
];
const String _xlinkAttr = 'xlink:href';
const String _hrefAttr = 'href';

String? _nonEmpty(String? v) => v == null || v.isEmpty ? null : v;

/// SVG2 plain `href` takes precedence over the deprecated `xlink:href`
/// @see https://www.w3.org/TR/SVG2/linking.html#XLinkRefAttrs
String? getGradientHref(web.Element gradient) =>
    _nonEmpty(gradient.getAttribute(_hrefAttr)) ??
    gradient.getAttribute(_xlinkAttr);

void recursivelyParseGradientsXlink(web.Document doc, web.Element gradient) {
  final href = getGradientHref(gradient);
  final xLink = href != null && href.isNotEmpty ? href.substring(1) : '';
  final referencedGradient = doc.getElementById(xLink);
  if (referencedGradient != null &&
      _nonEmpty(getGradientHref(referencedGradient)) != null) {
    recursivelyParseGradientsXlink(doc, referencedGradient);
  }
  if (referencedGradient != null) {
    for (final attr in _gradientsAttrs) {
      final value = referencedGradient.getAttribute(attr);
      if (!gradient.hasAttribute(attr) && value != null && value.isNotEmpty) {
        gradient.setAttribute(attr, value);
      }
    }
    if (gradient.children.length == 0) {
      final referenceClone = referencedGradient.cloneNode(true);
      while (referenceClone.firstChild != null) {
        gradient.appendChild(referenceClone.firstChild!);
      }
    }
  }
  gradient.removeAttribute(_xlinkAttr);
  gradient.removeAttribute(_hrefAttr);
}
