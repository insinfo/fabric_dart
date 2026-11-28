// Port of fabric.js `src/parser/normalizeValue.ts`.

import '../constants.dart'
    show CENTER, DEFAULT_SVG_FONT_SIZE, FILL, LEFT, NONE, RIGHT, STROKE;
import '../shapes/text/constants.dart' show TEXT_DECORATION_THICKNESS;
import '../typedefs.dart';
import '../util/misc/matrix.dart' show multiplyTransformMatrices;
import '../util/misc/svg_parsing.dart' show parseUnit;
import 'js_compat.dart';
import 'parse_transform_attribute.dart';

/// Returns `String | null | bool | List<double> | double` (TS union).
///
/// PORT NOTE: [fontSize] is nullable because in TS `parseAttributes` may pass
/// an unassigned (`undefined`) font size: JS default parameters then kick in
/// for `parseUnit`, and arithmetic with it yields `NaN`. Both behaviours are
/// reproduced.
Object? normalizeValue(
  String attr,
  Object? value,
  Map<String, dynamic>? parentAttributes,
  double? fontSize,
) {
  final isArray = value is List;
  Object? parsed; // double | List<double>
  Object? ouputValue = value;
  if ((attr == FILL || attr == STROKE) && value == NONE) {
    ouputValue = '';
  } else if (attr == 'strokeUniform') {
    return value == 'non-scaling-stroke';
  } else if (attr == 'strokeDashArray') {
    if (value == NONE) {
      ouputValue = null;
    } else {
      ouputValue = value
          .toString()
          .replaceAll(',', ' ')
          .split(RegExp(r'\s+'))
          .map(parseFloat)
          .toList();
    }
  } else if (attr == 'transformMatrix') {
    if (parentAttributes != null &&
        parentAttributes['transformMatrix'] != null) {
      ouputValue = multiplyTransformMatrices(
        parentAttributes['transformMatrix'] as TMat2D,
        parseTransformAttribute(value.toString()),
      );
    } else {
      ouputValue = parseTransformAttribute(value.toString());
    }
  } else if (attr == 'visible') {
    ouputValue = value != NONE && value != 'hidden';
    // display=none on parent element always takes precedence over child element
    if (parentAttributes != null && parentAttributes['visible'] == false) {
      ouputValue = false;
    }
  } else if (attr == 'opacity') {
    var opacity = parseFloat(value);
    if (parentAttributes != null && parentAttributes['opacity'] != null) {
      opacity *= (parentAttributes['opacity'] as num).toDouble();
    }
    ouputValue = opacity;
  } else if (attr == 'textAnchor' /* text-anchor */) {
    ouputValue = value == 'start'
        ? LEFT
        : value == 'end'
            ? RIGHT
            : CENTER;
  } else if (attr == 'charSpacing' || attr == TEXT_DECORATION_THICKNESS) {
    // parseUnit returns px and we convert it to em
    parsed = fontSize == null
        ? double.nan
        : (parseUnit(value.toString(), fontSize) / fontSize) * 1000;
  } else if (attr == 'paintFirst') {
    final str = value.toString();
    final fillIndex = str.indexOf(FILL);
    final strokeIndex = str.indexOf(STROKE);
    ouputValue = FILL;
    if (fillIndex > -1 && strokeIndex > -1 && strokeIndex < fillIndex) {
      ouputValue = STROKE;
    } else if (fillIndex == -1 && strokeIndex > -1) {
      ouputValue = STROKE;
    }
  } else if (attr == 'href' ||
      attr == 'xlink:href' ||
      attr == 'font' ||
      attr == 'id') {
    return value;
  } else if (attr == 'imageSmoothing') {
    return value == 'optimizeQuality';
  } else {
    if (isArray) {
      // TS: `value.map(parseUnit)` -> the index is passed as `fontSize`.
      var i = 0;
      parsed = value
          .map((v) => parseUnit(jsToString(v), (i++).toDouble()))
          .toList();
    } else {
      parsed = parseUnit(jsToString(value), fontSize ?? DEFAULT_SVG_FONT_SIZE);
    }
  }

  return !isArray && (parsed == null || (parsed as double).isNaN)
      ? ouputValue
      : parsed;
}
