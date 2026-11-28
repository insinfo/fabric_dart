// Port of fabric.js `src/parser/parseUseDirectives.ts`.

import 'package:web/web.dart' as web;

import 'apply_viewbox_transform.dart';
import 'constants.dart' show svgNS;
import 'get_multiple_nodes.dart';
import 'parse_style_string.dart';

void parseUseDirectives(web.Document doc) {
  final nodelist = getMultipleNodes(doc, ['use', 'svg:use']);
  const skipAttributes = ['x', 'y', 'xlink:href', 'href', 'transform'];

  for (final useElement in nodelist) {
    final useAttributes = useElement.attributes;

    final useAttrMap = <String, String>{};
    for (var i = 0; i < useAttributes.length; i++) {
      final attr = useAttributes.item(i)!;
      if (attr.value.isNotEmpty) useAttrMap[attr.name] = attr.value;
    }

    final href = _or(useAttrMap['xlink:href'], useAttrMap['href']) ?? '';
    final xlink = href.isEmpty ? '' : href.substring(1);

    if (xlink == '') {
      return;
    }
    final referencedElement = doc.getElementById(xlink);
    if (referencedElement == null) {
      // if we can't find the target of the xlink, consider this use tag bad, similar to no xlink
      return;
    }
    var clonedOriginal = referencedElement.cloneNode(true) as web.Element;

    final originalAttributes = clonedOriginal.attributes;

    final originalAttrMap = <String, String>{};
    for (var i = 0; i < originalAttributes.length; i++) {
      final attr = originalAttributes.item(i)!;
      if (attr.value.isNotEmpty) originalAttrMap[attr.name] = attr.value;
    }

    // Transform attribute needs to be merged in a particular way
    final x = useAttrMap['x'] ?? '0';
    final y = useAttrMap['y'] ?? '0';
    final transform = useAttrMap['transform'] ?? '';
    final currentTrans =
        '$transform ${originalAttrMap['transform'] ?? ''} translate($x, $y)';

    applyViewboxTransform(clonedOriginal);

    if (RegExp(r'^svg$', caseSensitive: false)
        .hasMatch(clonedOriginal.nodeName)) {
      // if is an SVG, create a group and apply all the attributes on top of it
      final el3 = clonedOriginal.ownerDocument!.createElementNS(svgNS, 'g');
      originalAttrMap
          .forEach((name, value) => el3.setAttributeNS(svgNS, name, value));
      // TS: `el3.append(...clonedOriginal.childNodes)`
      while (clonedOriginal.firstChild != null) {
        el3.appendChild(clonedOriginal.firstChild!);
      }
      clonedOriginal = el3;
    }

    for (var i = 0; i < useAttributes.length; i++) {
      final attr = useAttributes.item(i);
      if (attr == null) {
        continue;
      }
      final name = attr.name;
      final value = attr.value;
      if (skipAttributes.contains(name)) {
        continue;
      }

      if (name == 'style') {
        // when use has a style, merge the two styles, with the ref being priority (not use)
        // priority is by feature. an attribute for fill on the original element
        // will overwrite the fill in style or attribute for tha use
        final styleRecord = <String, dynamic>{};
        parseStyleString(value, styleRecord);
        // cleanup styleRecord from attributes of original
        originalAttrMap.forEach((name, value) {
          styleRecord[name] = value;
        });
        // now we can put in the style of the original that will overwrite the original attributes
        parseStyleString(originalAttrMap['style'] ?? '', styleRecord);
        final mergedStyles = styleRecord.entries
            .map((entry) => '${entry.key}:${entry.value}')
            .join(';');
        clonedOriginal.setAttribute(name, mergedStyles);
      } else {
        // set the attribute from use element only if the original does not have it already
        if (originalAttrMap[name] == null) {
          clonedOriginal.setAttribute(name, value);
        }
      }
    }

    clonedOriginal.setAttribute('transform', currentTrans);
    clonedOriginal.setAttribute('instantiated_by_use', '1');
    clonedOriginal.removeAttribute('id');
    useElement.parentNode!.replaceChild(clonedOriginal, useElement);
  }
}

String? _or(String? a, String? b) => a != null && a.isNotEmpty ? a : b;
