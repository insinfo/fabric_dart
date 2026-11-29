// Port of fabric.js `src/util/misc/textStyles.ts`.

import '../../constants.dart';
import '../../shapes/text/styled_text.dart'
    show TextStyle, TextStyleDeclaration;
import '../internals/clone_styles.dart';
import '../lang_string.dart';

/// TS: `{ start: number; end: number; style: TextStyleDeclaration }[]`.
///
/// PORT NOTE: kept as a list of JSON-like maps (`{'start', 'end', 'style'}`)
/// because it is the serialization format of text styles.
typedef TextStyleArray = List<Map<String, dynamic>>;

/// @param {Object} prevStyle first style to compare
/// @param {Object} thisStyle second style to compare
/// @param {boolean} forTextSpans whether to check overline, underline, and line-through properties
/// @return {boolean} true if the style changed
bool hasStyleChanged(
  TextStyleDeclaration prevStyle,
  TextStyleDeclaration thisStyle, [
  bool forTextSpans = false,
]) =>
    prevStyle['fill'] != thisStyle['fill'] ||
    prevStyle['stroke'] != thisStyle['stroke'] ||
    prevStyle['strokeWidth'] != thisStyle['strokeWidth'] ||
    prevStyle['fontSize'] != thisStyle['fontSize'] ||
    prevStyle['fontFamily'] != thisStyle['fontFamily'] ||
    prevStyle['fontWeight'] != thisStyle['fontWeight'] ||
    prevStyle['fontStyle'] != thisStyle['fontStyle'] ||
    prevStyle['textDecorationThickness'] !=
        thisStyle['textDecorationThickness'] ||
    prevStyle['textDecorationColor'] != thisStyle['textDecorationColor'] ||
    prevStyle['textBackgroundColor'] != thisStyle['textBackgroundColor'] ||
    prevStyle['deltaY'] != thisStyle['deltaY'] ||
    (forTextSpans &&
        (prevStyle['overline'] != thisStyle['overline'] ||
            prevStyle['underline'] != thisStyle['underline'] ||
            prevStyle['linethrough'] != thisStyle['linethrough']));

/// Returns the array form of a text object's inline styles property with styles grouped in ranges
/// rather than per character. This format is less verbose, and is better suited for storage
/// so it is used in serialization (not during runtime).
/// @param {object} styles per character styles for a text object
/// @param {String} text the text string that the styles are applied to
/// @return {{start: number, end: number, style: object}[]}
TextStyleArray stylesToArray(TextStyle styles, String text) {
  // PORT NOTE (perf): without any line style the loop below only counts
  // graphemes and always returns an empty array.
  if (styles.isEmpty) return [];
  final textLines = text.split(reNewline);
  final TextStyleArray stylesArray = [];
  var charIndex = -1;
  TextStyleDeclaration prevStyle = {};
  // clone style structure to prevent mutation
  styles = cloneStyles(styles);

  //loop through each textLine
  for (var i = 0; i < textLines.length; i++) {
    final chars = graphemeSplit(textLines[i]);
    final lineStyles = styles[i];
    if (lineStyles == null) {
      //no styles exist for this line, so add the line's length to the charIndex total and reset prevStyle
      charIndex += chars.length;
      prevStyle = {};
      continue;
    }
    //loop through each character of the current line
    for (var c = 0; c < chars.length; c++) {
      charIndex++;
      final thisStyle = lineStyles[c];
      //check if style exists for this character
      if (thisStyle != null && thisStyle.isNotEmpty) {
        if (hasStyleChanged(prevStyle, thisStyle, true)) {
          stylesArray.add({
            'start': charIndex,
            'end': charIndex + 1,
            'style': thisStyle,
          });
        } else {
          //if style is the same as previous character, increase end index
          final last = stylesArray[stylesArray.length - 1];
          last['end'] = (last['end'] as int) + 1;
        }
      }
      prevStyle = thisStyle ?? {};
    }
  }
  return stylesArray;
}

/// Converts a JSON-like per-character styles object (string keys) to [TextStyle].
TextStyle _toTextStyle(Map styles) {
  final TextStyle result = {};
  styles.forEach((line, chars) {
    final lineIndex = line is int ? line : int.parse('$line');
    final lineMap = <int, TextStyleDeclaration>{};
    (chars as Map).forEach((char, style) {
      final charIndex = char is int ? char : int.parse('$char');
      lineMap[charIndex] = Map<String, dynamic>.from(style as Map);
    });
    result[lineIndex] = lineMap;
  });
  return result;
}

/// Returns the object form of the styles property with styles that are assigned per
/// character rather than grouped by range. This format is more verbose, and is
/// only used during runtime (not for serialization/storage)
/// @param {Array} styles the serialized form of a text object's styles
/// @param {String} text the text string that the styles are applied to
/// @return {Object}
///
/// [styles] is a [TextStyleArray] (`List`) or a [TextStyle] / JSON map.
TextStyle stylesFromArray(Object styles, String text) {
  if (styles is! List) {
    // clone to prevent mutation
    return styles is TextStyle
        ? cloneStyles(styles)
        : _toTextStyle(styles as Map);
  }
  final textLines = text.split(reNewline);
  final TextStyle stylesObject = {};
  var charIndex = -1, styleIndex = 0;
  //loop through each textLine
  for (var i = 0; i < textLines.length; i++) {
    final chars = graphemeSplit(textLines[i]);

    //loop through each character of the current line
    for (var c = 0; c < chars.length; c++) {
      charIndex++;
      //check if there's a style collection that includes the current character
      final current =
          styleIndex < styles.length ? styles[styleIndex] as Map? : null;
      if (current != null &&
          (current['start'] as num) <= charIndex &&
          charIndex < (current['end'] as num)) {
        //create object for line index if it doesn't exist
        stylesObject[i] = stylesObject[i] ?? {};
        //assign a style at this character's index
        stylesObject[i]![c] = {
          ...Map<String, dynamic>.from((current['style'] as Map?) ?? const {}),
        };
        //if character is at the end of the current style collection, move to the next
        if (charIndex == (current['end'] as num) - 1) {
          styleIndex++;
        }
      }
    }
  }
  return stylesObject;
}
