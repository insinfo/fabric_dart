// Port of fabric.js `src/parser/doesSomeParentMatch.ts`.

import 'package:web/web.dart' as web;

import 'selector_matches.dart';

bool doesSomeParentMatch(web.Element element, List<String> selectors) {
  String? selector;
  var parentMatching = true;
  while (element.parentElement != null &&
      element.parentElement!.nodeType == 1 &&
      selectors.isNotEmpty) {
    if (parentMatching) {
      selector = selectors.removeLast();
    }
    element = element.parentElement!;
    parentMatching = selectorMatches(element, selector!);
  }
  return selectors.isEmpty;
}
