// Port of fabric.js `src/parser/elementMatchesRule.ts`.

import 'package:web/web.dart' as web;

import 'does_some_parent_match.dart';
import 'selector_matches.dart';

/// @private
bool elementMatchesRule(web.Element element, List<String> selectors) {
  var parentMatching = true;
  // start from rightmost selector.
  final firstMatching = selectorMatches(element, selectors.removeLast());
  if (firstMatching && selectors.isNotEmpty) {
    parentMatching = doesSomeParentMatch(element, selectors);
  }
  return firstMatching && parentMatching && selectors.isEmpty;
}
