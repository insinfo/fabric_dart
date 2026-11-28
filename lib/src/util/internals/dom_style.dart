// Port of fabric.js `src/util/internals/dom_style.ts`.
// TODO this file needs to go away, cross browser style support is not fabricjs domain.

import 'package:web/web.dart' as web;

/// wrapper for setting element's style
/// @param {HTMLElement} element an HTMLElement
/// @param {Object} styles to apply to element
void setStyle(web.HTMLElement element, Map<String, String> styles) {
  final elementStyle = element.style;
  styles
      .forEach((property, value) => elementStyle.setProperty(property, value));
}
