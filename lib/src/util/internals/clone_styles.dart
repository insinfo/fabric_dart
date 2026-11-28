// Port of fabric.js `src/util/internals/cloneStyles.ts`.

import '../../shapes/text/styled_text.dart'
    show TextStyle, TextStyleDeclaration;

TextStyle cloneStyles(TextStyle style) {
  final TextStyle newObj = {};
  for (final key in style.keys) {
    newObj[key] = <int, TextStyleDeclaration>{};
    for (final keyInner in style[key]!.keys) {
      newObj[key]![keyInner] = {...style[key]![keyInner]!};
    }
  }
  return newObj;
}
