// Port of fabric.js `src/parser/getCSSRules.ts`.

import 'package:web/web.dart' as web;

import 'typedefs.dart';

/// Returns CSS rules for a given SVG document
/// @param {HTMLElement} doc SVG document to parse
/// @return {Object} CSS rules of this document
CSSRules getCSSRules(web.Document doc) {
  final styles = doc.getElementsByTagName('style');
  final CSSRules allRules = {};

  // very crude parsing of style contents
  for (var i = 0; i < styles.length; i++) {
    final styleContents = (styles.item(i)!.textContent ?? '').replaceAll(
      // remove comments
      RegExp(r'\/\*[\s\S]*?\*\/'),
      '',
    );

    if (styleContents.trim() == '') {
      continue;
    }
    // recovers all the rule in this form `body { style code... }`
    // rules = styleContents.match(/[^{]*\{[\s\S]*?\}/g);
    final array = styleContents.split('}');
    array
        // remove empty rules and remove everything if we didn't split in at least 2 pieces
        .where((rule) => array.length > 1 && rule.trim().isNotEmpty)
        // at this point we have hopefully an array of rules `body { style code... `
        .forEach((rule) {
      // if there is more than one opening bracket and the rule starts with '@', it is likely
      // a nested at-rule like @media, @supports, @scope, etc. Ignore these as the code below
      // can not handle it.
      if ('{'.allMatches(rule).length > 1 && rule.trim().startsWith('@')) {
        return;
      }

      final match = rule.split('{');
      final ruleObj = <String, String>{};
      final declaration = match[1].trim();
      final propertyValuePairs = declaration
          .split(';')
          .where((pair) => pair.trim().isNotEmpty)
          .toList();

      for (var j = 0; j < propertyValuePairs.length; j++) {
        final pair = propertyValuePairs[j].split(':');
        final property = pair[0].trim();
        final value = pair[1].trim();
        ruleObj[property] = value;
      }
      rule = match[0].trim();
      rule.split(',').forEach((rule0) {
        rule0 =
            rule0.replaceFirst(RegExp('^svg', caseSensitive: false), '').trim();
        if (rule0 == '') {
          return;
        }
        allRules[rule0] = {
          ...(allRules[rule0] ?? {}),
          ...ruleObj,
        };
      });
    });
  }
  return allRules;
}
