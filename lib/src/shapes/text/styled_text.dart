// Port of fabric.js `src/shapes/Text/StyledText.ts`.

import '../../util/internals/js_compat.dart';
import '../object/fabric_object.dart';
import 'constants.dart';

/// TS: `Pick<FabricText, StylePropertiesType>` — a map keyed by the style
/// property names (`fill`, `fontSize`, ...).
typedef CompleteTextStyleDeclaration = Map<String, dynamic>;

/// TS: `Partial<CompleteTextStyleDeclaration>`.
typedef TextStyleDeclaration = Map<String, dynamic>;

/// TS: `{ [line: number | string]: { [char: number | string]: TextStyleDeclaration } }`
///
/// In Dart the keys are always `int` (line index -> char index -> style).
/// JSON input with string keys (`{"0": {"1": {...}}}`) is converted by
/// [toTextStyle].
typedef TextStyle = Map<int, Map<int, TextStyleDeclaration>>;

/// Result of `get2DCursorLocation`. TS: `{ charIndex: number; lineIndex: number }`.
class CursorLocation {
  CursorLocation({required this.lineIndex, required this.charIndex});

  int lineIndex;
  int charIndex;

  @override
  bool operator ==(Object other) =>
      other is CursorLocation &&
      other.lineIndex == lineIndex &&
      other.charIndex == charIndex;

  @override
  int get hashCode => Object.hash(lineIndex, charIndex);

  @override
  String toString() =>
      'CursorLocation(lineIndex: $lineIndex, charIndex: $charIndex)';
}

int? _toIntKey(Object? key) {
  if (key is int) return key;
  if (key is num) return key.toInt();
  if (key is String) return int.tryParse(key);
  return null;
}

final Type _textStyleType = <int, Map<int, TextStyleDeclaration>>{}.runtimeType;
final Type _lineStyleType = <int, TextStyleDeclaration>{}.runtimeType;
final Type _declarationType = <String, dynamic>{}.runtimeType;

TextStyleDeclaration _toDeclaration(Map style) =>
    style.runtimeType == _declarationType
        ? style as TextStyleDeclaration
        : <String, dynamic>{
            for (final e in style.entries) '${e.key}': e.value,
          };

Map<int, TextStyleDeclaration> _toLineStyle(Map line) {
  if (line.runtimeType == _lineStyleType) {
    final lineStyle = line as Map<int, TextStyleDeclaration>;
    for (final key in lineStyle.keys.toList()) {
      lineStyle[key] = _toDeclaration(lineStyle[key]!);
    }
    return lineStyle;
  }
  final Map<int, TextStyleDeclaration> lineStyle =
      <int, TextStyleDeclaration>{};
  line.forEach((charKey, style) {
    final charIndex = _toIntKey(charKey);
    if (charIndex == null || style is! Map) return;
    lineStyle[charIndex] = _toDeclaration(style);
  });
  return lineStyle;
}

/// Dart-only helper (no TS counterpart): converts a JSON-ish styles object
/// (string or int keys, any map implementation) to a [TextStyle].
///
/// When [value] already is a plain `<int, Map<int, Map<String, dynamic>>>{}`
/// the same instance is returned (its nested maps are normalized in place), so
/// that references are kept like in JS. Map literals whose inferred type is
/// narrower (e.g. `Map<String, int>` declarations) would accept the `is`
/// check by covariance but throw on writes, hence the runtime type checks.
TextStyle toTextStyle(Object? value) {
  if (value is Map && value.runtimeType == _textStyleType) {
    final styles = value as TextStyle;
    for (final key in styles.keys.toList()) {
      styles[key] = _toLineStyle(styles[key]!);
    }
    return styles;
  }
  final TextStyle result = <int, Map<int, TextStyleDeclaration>>{};
  if (value is Map) {
    value.forEach((lineKey, line) {
      final lineIndex = _toIntKey(lineKey);
      if (lineIndex == null || line is! Map) return;
      result[lineIndex] = _toLineStyle(line);
    });
  }
  return result;
}

/// Dart-only helper: keys of an int-keyed map in ascending order.
/// JS `for...in` over integer-like keys always iterates in ascending numeric
/// order (and over a snapshot of the keys), which some algorithms rely on.
List<int> sortedIntKeys(Map<int, dynamic> map) => map.keys.toList()..sort();

abstract class StyledText extends FabricObject {
  StyledText([super.options]);

  /// TS: `declare abstract styles: TextStyle`
  abstract TextStyle styles;

  /// TS: `declare protected abstract _textLines: string[][]`
  List<List<String>> get $textLines;

  /// TS: `declare protected _forceClearCache: boolean`
  bool $forceClearCache = false;

  /// TS: `static _styleProperties`
  static List<StylePropertiesType> $styleProperties = styleProperties;

  /// TS: `(this.constructor as typeof StyledText)._styleProperties`
  List<StylePropertiesType> get constructor$styleProperties =>
      StyledText.$styleProperties;

  CursorLocation get2DCursorLocation(int selectionStart,
      [bool skipWrapping = false]);

  @override
  Object? getProperty(String key) {
    switch (key) {
      case '_forceClearCache':
        return $forceClearCache;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case '_forceClearCache':
        $forceClearCache = identical(value, true);
        break;
      default:
        super.setProperty(key, value);
    }
  }

  /// Returns true if object has no styling or no styling in a line
  /// @param {Number} lineIndex , lineIndex is on wrapped lines.
  /// @return {Boolean}
  bool isEmptyStyles([int? lineIndex]) {
    if (lineIndex != null && styles[lineIndex] == null) {
      return true;
    }
    final Map<Object, Map<int, TextStyleDeclaration>> obj = lineIndex == null
        ? styles
        : <Object, Map<int, TextStyleDeclaration>>{'line': styles[lineIndex]!};
    for (final p1 in obj.keys) {
      for (final p2 in obj[p1]!.keys) {
        // ignore: unused_local_variable
        for (final p3 in obj[p1]![p2]!.keys) {
          return false;
        }
      }
    }
    return true;
  }

  /// Returns true if object has a style property or has it ina specified line
  /// This function is used to detect if a text will use a particular property or not.
  /// @param {String} property to check for
  /// @param {Number} lineIndex to check the style on
  /// @return {Boolean}
  bool styleHas(String property, [int? lineIndex]) {
    if (lineIndex != null && styles[lineIndex] == null) {
      return false;
    }
    final Map<int, Map<int, TextStyleDeclaration>> obj = lineIndex == null
        ? styles
        : <int, Map<int, TextStyleDeclaration>>{0: styles[lineIndex]!};
    for (final p1 in obj.keys) {
      for (final p2 in obj[p1]!.keys) {
        if (obj[p1]![p2]![property] != null) {
          return true;
        }
      }
    }
    return false;
  }

  /// Check if characters in a text have a value for a property
  /// whose value matches the textbox's value for that property.  If so,
  /// the character-level property is deleted.  If the character
  /// has no other properties, then it is also deleted.  Finally,
  /// if the line containing that character has no other characters
  /// then it also is deleted.
  void cleanStyle(String property) {
    final obj = styles;
    var stylesCount = 0, letterCount = 0, graphemeCount = 0;
    Object? stylePropertyValue;
    var allStyleObjectPropertiesMatch = true;
    for (final p1 in sortedIntKeys(obj)) {
      letterCount = 0;
      final line = obj[p1]!;
      for (final p2 in sortedIntKeys(line)) {
        final styleObject = line[p2] ?? <String, dynamic>{};
        final stylePropertyHasBeenSet = styleObject[property] != null;

        stylesCount++;

        if (stylePropertyHasBeenSet) {
          if (!jsTruthy(stylePropertyValue)) {
            stylePropertyValue = styleObject[property];
          } else if (styleObject[property] != stylePropertyValue) {
            allStyleObjectPropertiesMatch = false;
          }

          if (styleObject[property] == getProperty(property)) {
            styleObject.remove(property);
          }
        } else {
          allStyleObjectPropertiesMatch = false;
        }

        if (styleObject.isEmpty) {
          line.remove(p2);
        } else {
          letterCount++;
        }
      }

      if (letterCount == 0) {
        obj.remove(p1);
      }
    }
    // if every grapheme has the same style set then
    // delete those styles and set it on the parent
    for (var i = 0; i < $textLines.length; i++) {
      graphemeCount += $textLines[i].length;
    }
    if (allStyleObjectPropertiesMatch && stylesCount == graphemeCount) {
      setProperty(property, stylePropertyValue);
      removeStyle(property);
    }
  }

  /// Remove a style property or properties from all individual character styles
  /// in a text object.  Deletes the character style object if it contains no other style
  /// props.  Deletes a line style object if it contains no other character styles.
  ///
  /// @param {String} props The property to remove from character styles.
  void removeStyle(String property) {
    final obj = styles;
    for (final lineNum in sortedIntKeys(obj)) {
      final line = obj[lineNum]!;
      for (final charNum in sortedIntKeys(line)) {
        line[charNum]!.remove(property);
        if (line[charNum]!.isEmpty) {
          line.remove(charNum);
        }
      }
      if (line.isEmpty) {
        obj.remove(lineNum);
      }
    }
  }

  void _extendStyles(int index, TextStyleDeclaration style) {
    final loc = get2DCursorLocation(index);
    final lineIndex = loc.lineIndex, charIndex = loc.charIndex;

    if (!$getLineStyle(lineIndex)) {
      $setLineStyle(lineIndex);
    }

    final merged = <String, dynamic>{
      // first create a new object that is a merge of existing and new
      ...$getStyleDeclaration(lineIndex, charIndex),
      ...style,
    };
    // use the predicate to discard undefined values
    final newStyle = <String, dynamic>{
      for (final entry in merged.entries)
        if (entry.value != null) entry.key: entry.value,
    };

    // finally assign to the old position the new style
    $setStyleDeclaration(lineIndex, charIndex, newStyle);
  }

  /// Gets style of a current selection/cursor (at the start position)
  /// @param {Number} startIndex Start index to get styles at
  /// @param {Number} endIndex End index to get styles at, if not specified startIndex + 1
  /// @param {Boolean} [complete] get full style or not
  /// @return {Array} styles an array with one, zero or more Style objects
  List<TextStyleDeclaration> getSelectionStyles(int startIndex,
      [int? endIndex, bool? complete]) {
    final styles = <TextStyleDeclaration>[];
    final end = (endIndex == null || endIndex == 0) ? startIndex : endIndex;
    for (var i = startIndex; i < end; i++) {
      styles.add(getStyleAtPosition(i, complete));
    }
    return styles;
  }

  /// Gets style of a current selection/cursor position
  /// @param {Number} position  to get styles at
  /// @param {Boolean} [complete] full style if true
  /// @return {Object} style Style object at a specified index
  /// @private
  TextStyleDeclaration getStyleAtPosition(int position, [bool? complete]) {
    final loc = get2DCursorLocation(position);
    return complete == true
        ? getCompleteStyleDeclaration(loc.lineIndex, loc.charIndex)
        : $getStyleDeclaration(loc.lineIndex, loc.charIndex);
  }

  /// Sets style of a current selection, if no selection exist, do not set anything.
  /// @param {Object} styles Styles object
  /// @param {Number} startIndex Start index to get styles at
  /// @param {Number} [endIndex] End index to get styles at, if not specified startIndex + 1
  void setSelectionStyles(Map<String, dynamic> styles, int startIndex,
      [int? endIndex]) {
    final end = (endIndex == null || endIndex == 0) ? startIndex : endIndex;
    for (var i = startIndex; i < end; i++) {
      _extendStyles(i, styles);
    }
    /* not included in _extendStyles to avoid clearing cache more than once */
    $forceClearCache = true;
  }

  /// Get a reference, not a clone, to the style object for a given character,
  /// if no style is set for a line or char, return a new empty object.
  /// This is tricky and confusing because when you get an empty object you can't
  /// determine if it is a reference or a new one.
  /// @TODO this should always return a reference or always a clone or undefined when necessary.
  /// @protected
  /// @param {Number} lineIndex
  /// @param {Number} charIndex
  /// @return {TextStyleDeclaration} a style object reference to the existing one or a new empty object when undefined
  TextStyleDeclaration $getStyleDeclaration(int lineIndex, int charIndex) {
    final lineStyle = styles[lineIndex];
    return lineStyle != null
        ? (lineStyle[charIndex] ?? <String, dynamic>{})
        : <String, dynamic>{};
  }

  /// return a new object that contains all the style property for a character
  /// the object returned is newly created
  /// @param {Number} lineIndex of the line where the character is
  /// @param {Number} charIndex position of the character on the line
  /// @return {Object} style object
  CompleteTextStyleDeclaration getCompleteStyleDeclaration(
      int lineIndex, int charIndex) {
    // PORT NOTE (perf): same result as the TS
    // `{...pick(this, styleProperties), ...this._getStyleDeclaration(l, c)}`
    // with one property read per key and the char style copied in place.
    final result = <String, dynamic>{};
    final keys = constructor$styleProperties;
    for (var i = 0; i < keys.length; i++) {
      final key = keys[i];
      final value = getProperty(key);
      // TS `pick` keeps only `key in this`: `textDecorationColor` is the
      // only style property declared without a default (undefined, not
      // picked, until it is set)
      if (value != null || key != TEXT_DECORATION_COLOR || hasProperty(key)) {
        result[key] = value;
      }
    }
    final charStyle = $getStyleDeclaration(lineIndex, charIndex);
    if (charStyle.isNotEmpty) {
      for (final key in charStyle.keys) {
        result[key] = charStyle[key];
      }
    }
    return result;
  }

  /// @param {Number} lineIndex
  /// @param {Number} charIndex
  /// @param {Object} style
  /// @private
  void $setStyleDeclaration(
      int lineIndex, int charIndex, TextStyleDeclaration style) {
    styles[lineIndex]![charIndex] = style;
  }

  ///
  /// @param {Number} lineIndex
  /// @param {Number} charIndex
  /// @private
  void $deleteStyleDeclaration(int lineIndex, int charIndex) {
    styles[lineIndex]!.remove(charIndex);
  }

  /// @param {Number} lineIndex
  /// @return {Boolean} if the line exists or not
  /// @private
  bool $getLineStyle(int lineIndex) {
    return styles[lineIndex] != null;
  }

  /// Set the line style to an empty object so that is initialized
  /// @param {Number} lineIndex
  /// @private
  void $setLineStyle(int lineIndex) {
    styles[lineIndex] = <int, TextStyleDeclaration>{};
  }

  void $deleteLineStyle(int lineIndex) {
    styles.remove(lineIndex);
  }
}
