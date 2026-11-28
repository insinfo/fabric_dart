// Port of fabric.js `src/parser/getGlobalStylesForElement.ts`.

import 'package:web/web.dart' as web;

import 'element_matches_rule.dart';
import 'typedefs.dart';

/// @private
Map<String, String> getGlobalStylesForElement(
  web.Element element, [
  CSSRules? cssRules,
]) {
  cssRules ??= {};
  var styles = <String, String>{};
  for (final rule in cssRules.keys) {
    if (elementMatchesRule(element, rule.split(' '))) {
      styles = {
        ...styles,
        ...cssRules[rule]!,
      };
    }
  }
  return styles;
}
