// Port of fabric.js `src/parser/selectorMatches.ts`.

import 'package:web/web.dart' as web;

bool selectorMatches(web.Element element, String selector) {
  final nodeName = element.nodeName;
  final classNames = element.getAttribute('class');
  final id = element.getAttribute('id');
  const azAz = r'(?![a-zA-Z\-]+)';
  RegExp matcher;
  // i check if a selector matches slicing away part from it.
  // if i get empty string i should match
  matcher = RegExp('^' + nodeName, caseSensitive: false);
  selector = selector.replaceFirst(matcher, '');
  if (id != null && id.isNotEmpty && selector.isNotEmpty) {
    matcher = RegExp('#' + id + azAz, caseSensitive: false);
    selector = selector.replaceFirst(matcher, '');
  }
  if (classNames != null && classNames.isNotEmpty && selector.isNotEmpty) {
    final splitClassNames = classNames.split(' ');
    for (var i = splitClassNames.length - 1; i >= 0; i--) {
      matcher = RegExp(r'\.' + splitClassNames[i] + azAz, caseSensitive: false);
      selector = selector.replaceFirst(matcher, '');
    }
  }
  return selector.isEmpty;
}
