// Port of fabric.js `src/util/misc/svgParsing.ts`.

import '../../color/color.dart';
import '../../config.dart';
import '../../constants.dart';
import '../../typedefs.dart';
import '../internals/js_compat.dart';
import '../internals/svg_export_check.dart';
import '../lang_string.dart';
import '../type_assertions.dart';
import 'to_fixed.dart';

/// Returns array of attributes for given svg that fabric parses
/// @param {SVGElementName} type Type of svg element (eg. 'circle')
/// @return {Array} string names of supported attributes
List<String> getSvgAttributes(SVGElementName type) {
  final commonAttributes = ['instantiated_by_use', 'style', 'id', 'class'];
  switch (type) {
    case 'linearGradient':
      return [
        ...commonAttributes,
        'x1',
        'y1',
        'x2',
        'y2',
        'gradientUnits',
        'gradientTransform',
      ];
    case 'radialGradient':
      return [
        ...commonAttributes,
        'gradientUnits',
        'gradientTransform',
        'cx',
        'cy',
        'r',
        'fx',
        'fy',
        'fr',
      ];
    case 'stop':
      return [...commonAttributes, 'offset', 'stop-color', 'stop-opacity'];
  }
  return commonAttributes;
}

final RegExp _reUnit = RegExp(r'\D{0,2}$');

/// Converts from attribute value to pixel value if applicable.
/// Returns converted pixels or original value not converted.
/// @param {string} value number to operate on
/// @param {number} fontSize
/// @return {number}
double parseUnit(String value, [double fontSize = DEFAULT_SVG_FONT_SIZE]) {
  final unit = _reUnit.firstMatch(value), number = parseFloat(value);
  final dpi = config.DPI;
  switch (unit?.group(0)) {
    case 'mm':
      return (number * dpi) / 25.4;

    case 'cm':
      return (number * dpi) / 2.54;

    case 'in':
      return number * dpi;

    case 'pt':
      return (number * dpi) / 72; // or * 4 / 3

    case 'pc':
      return ((number * dpi) / 72) * 12; // or * 16

    case 'em':
      return number * fontSize;

    default:
      return number;
  }
}

/// `'meet' | 'slice'`
typedef MeetOrSlice = String;

/// `'Min' | 'Mid' | 'Max' | 'none'`
typedef MinMidMax = String;

/// TS: `{ meetOrSlice, alignX, alignY }`
class TPreserveArParsed {
  TPreserveArParsed({
    required this.meetOrSlice,
    required this.alignX,
    required this.alignY,
  });

  MeetOrSlice meetOrSlice;
  MinMidMax alignX;
  MinMidMax alignY;
}

String _slice(String s, int start, int end) {
  if (start >= s.length) return '';
  return s.substring(start, end > s.length ? s.length : end);
}

// align can be either none or undefined or a combination of mid/max
List<MinMidMax> _parseAlign(String? align) {
  //divide align in alignX and alignY
  if (align != null && align.isNotEmpty && align != NONE) {
    return [_slice(align, 1, 4), _slice(align, 5, 8)];
  } else if (align == NONE) {
    return [align!, align];
  }
  return ['Mid', 'Mid'];
}

/// Parse preserveAspectRatio attribute from element
/// https://developer.mozilla.org/en-US/docs/Web/SVG/Attribute/preserveAspectRatio
/// @param {string} attribute to be parsed
/// @return {Object} an object containing align and meetOrSlice attribute
TPreserveArParsed parsePreserveAspectRatioAttribute(String attribute) {
  final parts = attribute.trim().split(' ');
  final firstPart = parts[0];
  final secondPart = parts.length > 1 ? parts[1] : null;
  final align = _parseAlign(firstPart);
  return TPreserveArParsed(
    meetOrSlice:
        (secondPart != null && secondPart.isNotEmpty) ? secondPart : 'meet',
    alignX: align[0],
    alignY: align[1],
  );
}

/// Adobe Illustrator (at least CS5) is unable to render rgba()-based fill values
/// we work around it by "moving" alpha channel into opacity attribute and setting fill's alpha to 1
/// @param prop
/// @param value
/// @param {boolean} inlineStyle The default is inline style, the separator used is ":", The other is "="
/// @returns
///
/// [value] is a color `String`, a filler (Gradient/Pattern) or `null`.
String colorPropToSVG(String prop, [Object? value, bool inlineStyle = true]) {
  String colorValue;
  String? opacityValue;
  if (!jsTruthy(value)) {
    colorValue = 'none';
  } else if (isFiller(value)) {
    colorValue = 'url(#SVGID_${escapeXml((value as dynamic).id as Object)})';
  } else {
    final rawValue = jsToString(value);
    if (isSafeSvgStyleValue(rawValue)) {
      final color = Color(rawValue), opacity = color.getAlpha();

      colorValue = color.toRgb();
      if (opacity != 1) {
        opacityValue = jsNumToString(opacity);
      }
    } else {
      colorValue = Color('black').toRgb();
    }
  }

  if (inlineStyle) {
    return '$prop: $colorValue; ${opacityValue != null && opacityValue.isNotEmpty ? '$prop-opacity: $opacityValue; ' : ''}';
  } else {
    return '$prop="$colorValue" ${opacityValue != null && opacityValue.isNotEmpty ? '$prop-opacity="$opacityValue" ' : ''}';
  }
}

String createSVGRect(String color, TBBox bbox, [int? precision]) {
  final p = precision ?? config.NUM_FRACTION_DIGITS;
  final svgColor = colorPropToSVG(FILL, color, false);
  final values = [bbox.left, bbox.top, bbox.width, bbox.height]
      .map((value) => jsNumToString(toFixed(value, p)))
      .toList();
  return '<rect $svgColor x="${values[0]}" y="${values[1]}" width="${values[2]}" height="${values[3]}"></rect>';
}
