// Port of fabric.js `src/parser/hasInvalidAncestor.ts`.

import 'package:web/web.dart' as web;

import 'constants.dart';
import 'get_svg_regex.dart';
import 'get_tag_name.dart';

final RegExp _svgInvalidAncestorsRegEx = getSvgRegex(svgInvalidAncestors);

bool hasInvalidAncestor(web.Element element) {
  web.Element? element0 = element;
  while (element0 != null && (element0 = element0.parentElement) != null) {
    final el = element0!;
    final attr = el.getAttribute('instantiated_by_use');
    if (el.nodeName.isNotEmpty &&
        _svgInvalidAncestorsRegEx.hasMatch(getTagName(el)) &&
        (attr == null || attr.isEmpty)) {
      return true;
    }
  }
  return false;
}
