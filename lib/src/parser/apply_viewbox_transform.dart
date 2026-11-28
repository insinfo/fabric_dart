// Port of fabric.js `src/parser/applyViewboxTransform.ts`.

import 'package:web/web.dart' as web;

import '../constants.dart' show NONE;
import '../util/misc/svg_parsing.dart'
    show parsePreserveAspectRatioAttribute, parseUnit;
import 'constants.dart' show reViewBoxAttrValue, svgNS, svgViewBoxElementsRegEx;
import 'js_compat.dart';

/// TS: `ParsedViewboxTransform = Partial<{ width, height, minX, minY,
/// viewBoxWidth, viewBoxHeight }>`.
///
/// PORT NOTE: represented as a `Map<String, dynamic>` (only the keys that TS
/// sets are present), because it is spread into the parsing `options` map.
typedef ParsedViewboxTransform = Map<String, dynamic>;

/// Add a <g> element that envelop all child elements and makes the viewbox transformMatrix descend on all elements
ParsedViewboxTransform applyViewboxTransform(web.Element element) {
  if (!svgViewBoxElementsRegEx.hasMatch(element.nodeName)) {
    return {};
  }
  final viewBoxAttr = element.getAttribute('viewBox');
  double scaleX = 1;
  double scaleY = 1;
  String matrix;
  web.Element el;
  final widthAttr = element.getAttribute('width');
  final heightAttr = element.getAttribute('height');
  // TS: `element.getAttribute('x') || 0` -> String | 0
  final xAttr = element.getAttribute('x');
  final yAttr = element.getAttribute('y');
  final Object x = xAttr != null && xAttr.isNotEmpty ? xAttr : 0;
  final Object y = yAttr != null && yAttr.isNotEmpty ? yAttr : 0;
  final hasXorY = jsTruthy(x) || jsTruthy(y);
  final goodViewbox = viewBoxAttr != null &&
      viewBoxAttr.isNotEmpty &&
      reViewBoxAttrValue.hasMatch(viewBoxAttr);
  final missingViewBox = !goodViewbox;
  final missingDimAttr = widthAttr == null ||
      widthAttr.isEmpty ||
      heightAttr == null ||
      heightAttr.isEmpty ||
      widthAttr == '100%' ||
      heightAttr == '100%';

  var translateMatrix = '';
  double widthDiff = 0;
  double heightDiff = 0;

  String xyString(Object v) => jsTruthy(v) ? v.toString() : '0';

  if (missingViewBox) {
    if (hasXorY &&
        element.parentNode != null &&
        element.parentNode!.nodeName != '#document') {
      translateMatrix = ' translate(' +
          jsNumToString(parseUnit(xyString(x))) +
          ' ' +
          jsNumToString(parseUnit(xyString(y))) +
          ') ';
      matrix = (element.getAttribute('transform') ?? '') + translateMatrix;
      element.setAttribute('transform', matrix);
      element.removeAttribute('x');
      element.removeAttribute('y');
    }
  }

  if (missingViewBox && missingDimAttr) {
    return {
      'width': 0.0,
      'height': 0.0,
    };
  }

  final ParsedViewboxTransform parsedDim = {
    'width': 0.0,
    'height': 0.0,
  };

  if (missingViewBox) {
    parsedDim['width'] = parseUnit(widthAttr!);
    parsedDim['height'] = parseUnit(heightAttr!);
    // set a transform for elements that have x y and are inner(only) SVGs
    return parsedDim;
  }

  final pasedViewBox = reViewBoxAttrValue.firstMatch(viewBoxAttr)!;
  final minX = -parseFloat(pasedViewBox.group(1));
  final minY = -parseFloat(pasedViewBox.group(2));
  final viewBoxWidth = parseFloat(pasedViewBox.group(3));
  final viewBoxHeight = parseFloat(pasedViewBox.group(4));
  parsedDim['minX'] = minX;
  parsedDim['minY'] = minY;
  parsedDim['viewBoxWidth'] = viewBoxWidth;
  parsedDim['viewBoxHeight'] = viewBoxHeight;
  double width, height;
  if (missingDimAttr) {
    parsedDim['width'] = width = viewBoxWidth;
    parsedDim['height'] = height = viewBoxHeight;
  } else {
    parsedDim['width'] = width = parseUnit(widthAttr);
    parsedDim['height'] = height = parseUnit(heightAttr);
    scaleX = width / viewBoxWidth;
    scaleY = height / viewBoxHeight;
  }

  // default is to preserve aspect ratio
  final preserveAspectRatio = parsePreserveAspectRatioAttribute(
    element.getAttribute('preserveAspectRatio') ?? '',
  );
  if (preserveAspectRatio.alignX != NONE) {
    //translate all container for the effect of Mid, Min, Max
    if (preserveAspectRatio.meetOrSlice == 'meet') {
      scaleY = scaleX = scaleX > scaleY ? scaleY : scaleX;
      // calculate additional translation to move the viewbox
    }
    if (preserveAspectRatio.meetOrSlice == 'slice') {
      scaleY = scaleX = scaleX > scaleY ? scaleX : scaleY;
      // calculate additional translation to move the viewbox
    }
    widthDiff = width - viewBoxWidth * scaleX;
    heightDiff = height - viewBoxHeight * scaleX;
    if (preserveAspectRatio.alignX == 'Mid') {
      widthDiff /= 2;
    }
    if (preserveAspectRatio.alignY == 'Mid') {
      heightDiff /= 2;
    }
    if (preserveAspectRatio.alignX == 'Min') {
      widthDiff = 0;
    }
    if (preserveAspectRatio.alignY == 'Min') {
      heightDiff = 0;
    }
  }

  // TS: `x === 0 && y === 0` is only true when the attributes are missing
  // (a present attribute is a string and never `=== 0`).
  if (scaleX == 1 &&
      scaleY == 1 &&
      minX == 0 &&
      minY == 0 &&
      x == 0 &&
      y == 0) {
    return parsedDim;
  }
  if (hasXorY && element.parentNode!.nodeName != '#document') {
    translateMatrix = ' translate(' +
        jsNumToString(parseUnit(xyString(x))) +
        ' ' +
        jsNumToString(parseUnit(xyString(y))) +
        ') ';
  }

  matrix = translateMatrix +
      ' matrix(' +
      jsNumToString(scaleX) +
      ' 0' +
      ' 0 ' +
      jsNumToString(scaleY) +
      ' ' +
      jsNumToString(minX * scaleX + widthDiff) +
      ' ' +
      jsNumToString(minY * scaleY + heightDiff) +
      ') ';
  // seems unused.
  // parsedDim.viewboxTransform = parseTransformAttribute(matrix);
  if (element.nodeName == 'svg') {
    el = element.ownerDocument!.createElementNS(svgNS, 'g');
    // element.firstChild != null
    while (element.firstChild != null) {
      el.appendChild(element.firstChild!);
    }
    element.appendChild(el);
  } else {
    el = element;
    el.removeAttribute('x');
    el.removeAttribute('y');
    // TS: `el.getAttribute('transform') + matrix` (null -> 'null').
    matrix = (el.getAttribute('transform') ?? 'null') + matrix;
  }
  el.setAttribute('transform', matrix);
  return parsedDim;
}
