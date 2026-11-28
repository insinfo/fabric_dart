// Port of fabric.js `src/parser/parseFontDeclaration.ts`.

import '../constants.dart' show NORMAL;
import '../util/misc/svg_parsing.dart' show parseUnit;
import 'constants.dart' show reFontDeclaration;
import 'js_compat.dart';

/// Parses a short font declaration, building adding its properties to a style object
/// @param {String} value font declaration
/// @param {Object} oStyle definition
void parseFontDeclaration(String value, Map<String, dynamic> oStyle) {
  final match = reFontDeclaration.firstMatch(value);

  if (match == null) {
    return;
  }
  final fontStyle = match.group(1),
      // font variant is not used
      // fontVariant = match[2],
      fontWeight = match.group(3),
      fontSize = match.group(4),
      lineHeight = match.group(5),
      fontFamily = match.group(6);

  if (fontStyle != null && fontStyle.isNotEmpty) {
    oStyle['fontStyle'] = fontStyle;
  }
  if (fontWeight != null && fontWeight.isNotEmpty) {
    oStyle['fontWeight'] =
        parseFloat(fontWeight).isNaN ? fontWeight : parseFloat(fontWeight);
  }
  if (fontSize != null && fontSize.isNotEmpty) {
    oStyle['fontSize'] = parseUnit(fontSize);
  }
  if (fontFamily != null && fontFamily.isNotEmpty) {
    oStyle['fontFamily'] = fontFamily;
  }
  if (lineHeight != null && lineHeight.isNotEmpty) {
    oStyle['lineHeight'] = lineHeight == NORMAL ? 1 : lineHeight;
  }
}
