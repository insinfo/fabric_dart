// Port of fabric.js `src/shapes/Textbox.ts`.

import 'dart:math' as math;

import '../common_methods.dart';
import '../controls/common_controls.dart';
import 'i_text/i_text.dart';
import 'object/object.dart';
import 'text/constants.dart';
import 'text/styled_text.dart';
import 'text/text.dart';

// @TODO: Many things here are configuration related and shouldn't be on the class nor prototype
// regexes, list of properties that are not suppose to change by instances, magic consts.
// this will be a separated effort
Map<String, dynamic> textboxDefaultValues = <String, dynamic>{
  'minWidth': 20.0,
  'dynamicMinWidth': 2.0,
  'lockScalingFlip': true,
  'noScaleCache': false,
  '_wordJoiners': RegExp(r'[ \t\r]'),
  'splitByGrapheme': false,
};

/// TS: `{ word: string[]; width: number }`
typedef GraphemeWordData = ({List<String> word, double width});

/// TS: `GraphemeData`
class GraphemeData {
  GraphemeData({required this.wordsData, required this.largestWordWidth});

  List<List<GraphemeWordData>> wordsData;
  double largestWordWidth;
}

/// TS: `{ line: number; offset: number }`
typedef StyleMapEntry = ({int line, int offset});

/// TS: `Record<string, { line: number; offset: number }>`
typedef StyleMap = Map<int, StyleMapEntry>;

/// Textbox class, based on IText, allows the user to resize the text rectangle
/// and wraps lines automatically. Textboxes have their Y scaling locked, the
/// user can only change width. Height is adjusted automatically based on the
/// wrapping of lines.
class Textbox extends IText {
  /// Minimum width of textbox, in pixels.
  /// @type Number
  double minWidth = 20;

  /// Minimum calculated width of a textbox, in pixels.
  /// fixed to 2 so that an empty textbox cannot go to 0
  /// and is still selectable without text.
  /// @type Number
  double dynamicMinWidth = 2;

  /// Use this boolean property in order to split strings that have no white space concept.
  /// this is a cheap way to help with chinese/japanese
  /// @type Boolean
  /// @since 2.6.0
  bool splitByGrapheme = false;

  RegExp $wordJoiners = RegExp(r'[ \t\r]');

  StyleMap? $styleMap;

  bool isWrapping = false;

  static const String classType = 'Textbox';
  @override
  String get constructorType => classType;

  static List<String> textLayoutProperties = [
    ...FabricText.textLayoutProperties,
    'width',
  ];
  @override
  List<String> get constructorTextLayoutProperties =>
      Textbox.textLayoutProperties;

  static Map<String, dynamic> ownDefaults = textboxDefaultValues;

  static Map<String, dynamic> getDefaults() => {
        ...IText.getDefaults(),
        ...Textbox.ownDefaults,
      };
  @override
  Map<String, dynamic> constructorGetDefaults() => Textbox.getDefaults();

  /// Constructor
  /// @param {String} text Text string
  /// @param {Object} [options] Options object
  Textbox(String text, [Map<String, dynamic>? options])
      : super(text, <String, dynamic>{...Textbox.ownDefaults, ...?options});

  /// Creates the default control object.
  /// If you prefer to have on instance of controls shared among all objects
  /// make this function return an empty object and add controls to the ownDefaults object
  static Map<String, dynamic> createControls() {
    return <String, dynamic>{'controls': createTextboxDefaultControls()};
  }

  @override
  Map<String, dynamic> constructorCreateControls() => Textbox.createControls();

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'minWidth':
        return minWidth;
      case 'dynamicMinWidth':
        return dynamicMinWidth;
      case 'splitByGrapheme':
        return splitByGrapheme;
      case '_wordJoiners':
        return $wordJoiners;
      case '_styleMap':
        return $styleMap;
      case 'isWrapping':
        return isWrapping;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'minWidth':
        minWidth = toDouble(value);
        break;
      case 'dynamicMinWidth':
        dynamicMinWidth = toDouble(value);
        break;
      case 'splitByGrapheme':
        splitByGrapheme = identical(value, true);
        break;
      case '_wordJoiners':
        $wordJoiners = value as RegExp;
        break;
      case '_styleMap':
        $styleMap = value as StyleMap?;
        break;
      case 'isWrapping':
        isWrapping = identical(value, true);
        break;
      default:
        super.setProperty(key, value);
    }
  }

  /// Unlike superclass's version of this function, Textbox does not update
  /// its width.
  /// @private
  /// @override
  @override
  void initDimensions() {
    if (initialized != true) {
      return;
    }
    if (isEditing) {
      initDelayedCursor();
    }
    $clearCache();
    // clear dynamicMinWidth as it will be different after we re-wrap line
    dynamicMinWidth = 0;
    // wrap lines
    $styleMap = $generateStyleMap($splitText());
    // if after wrapping, the width is smaller than dynamicMinWidth, change the width and re-wrap
    if (dynamicMinWidth > width) {
      $set('width', dynamicMinWidth);
    }
    if (textAlign.contains(JUSTIFY)) {
      // once text is measured we need to make space fatter to make justified text.
      enlargeSpaces();
    }
    // clear cache and re-calculate height
    height = calcTextHeight();
  }

  /// Generate an object that translates the style object so that it is
  /// broken up by visual lines (new lines and automatic wrapping).
  /// The original text styles object is broken up by actual lines (new lines only),
  /// which is only sufficient for Text / IText
  /// @private
  StyleMap $generateStyleMap(TextLinesInfo textInfo) {
    var realLineCount = 0, realLineCharCount = 0, charCount = 0;
    final StyleMap map = <int, StyleMapEntry>{};

    String graphemeAt(int index) => index < textInfo.graphemeText.length
        ? textInfo.graphemeText[index]
        : 'undefined';

    for (var i = 0; i < textInfo.graphemeLines.length; i++) {
      if (graphemeAt(charCount) == '\n' && i > 0) {
        realLineCharCount = 0;
        charCount++;
        realLineCount++;
      } else if (!splitByGrapheme &&
          $reSpaceAndTab.hasMatch(graphemeAt(charCount)) &&
          i > 0) {
        // this case deals with space's that are removed from end of lines when wrapping
        realLineCharCount++;
        charCount++;
      }

      map[i] = (line: realLineCount, offset: realLineCharCount);

      charCount += textInfo.graphemeLines[i].length;
      realLineCharCount += textInfo.graphemeLines[i].length;
    }

    return map;
  }

  /// Returns true if object has a style property or has it on a specified line
  /// @param {Number} [lineIndex]
  /// @return {Boolean}
  @override
  bool styleHas(String property, [int? lineIndex]) {
    if (lineIndex != null && $styleMap != null && !isWrapping) {
      final map = $styleMap![lineIndex];
      if (map != null) {
        lineIndex = map.line;
      }
    }
    return super.styleHas(property, lineIndex);
  }

  /// Returns true if object has no styling or no styling in a line
  /// @param {Number} [lineIndex] lineIndex is on wrapped lines.
  /// @return {Boolean}
  @override
  bool isEmptyStyles([int? lineIndex]) {
    if (lineIndex == null) {
      return super.isEmptyStyles();
    }
    var offset = 0;
    int? nextLineIndex;
    int? nextOffset;
    var shouldLimit = false;
    final map = $styleMap![lineIndex], mapNextLine = $styleMap![lineIndex + 1];
    if (map != null) {
      lineIndex = map.line;
      offset = map.offset;
    }
    if (mapNextLine != null) {
      nextLineIndex = mapNextLine.line;
      shouldLimit = nextLineIndex == lineIndex;
      nextOffset = mapNextLine.offset;
    }
    final lineStyles = styles[lineIndex];
    if (lineStyles != null) {
      for (final charIndexNumber in sortedIntKeys(lineStyles)) {
        if (charIndexNumber >= offset &&
            (!shouldLimit || charIndexNumber < nextOffset!)) {
          // ignore: unused_local_variable
          for (final property in lineStyles[charIndexNumber]!.keys) {
            return false;
          }
        }
      }
    }
    return true;
  }

  /// @protected
  /// @param {Number} lineIndex
  /// @param {Number} charIndex
  /// @return {TextStyleDeclaration} a style object reference to the existing one or a new empty object when undefined
  @override
  TextStyleDeclaration $getStyleDeclaration(int lineIndex, int charIndex) {
    if ($styleMap != null && !isWrapping) {
      final map = $styleMap![lineIndex];
      if (map == null) {
        return <String, dynamic>{};
      }
      lineIndex = map.line;
      charIndex = map.offset + charIndex;
    }
    return super.$getStyleDeclaration(lineIndex, charIndex);
  }

  /// @param {Number} lineIndex
  /// @param {Number} charIndex
  /// @param {Object} style
  /// @private
  @override
  void $setStyleDeclaration(
      int lineIndex, int charIndex, TextStyleDeclaration style) {
    final map = $styleMap![lineIndex]!;
    super.$setStyleDeclaration(map.line, map.offset + charIndex, style);
  }

  /// @param {Number} lineIndex
  /// @param {Number} charIndex
  /// @private
  @override
  void $deleteStyleDeclaration(int lineIndex, int charIndex) {
    final map = $styleMap![lineIndex]!;
    super.$deleteStyleDeclaration(map.line, map.offset + charIndex);
  }

  /// probably broken need a fix
  /// Returns the real style line that correspond to the wrapped lineIndex line
  /// Used just to verify if the line does exist or not.
  /// @param {Number} lineIndex
  /// @returns {Boolean} if the line exists or not
  /// @private
  @override
  bool $getLineStyle(int lineIndex) {
    final map = $styleMap![lineIndex]!;
    return styles[map.line] != null;
  }

  /// Set the line style to an empty object so that is initialized
  /// @param {Number} lineIndex
  /// @param {Object} style
  /// @private
  @override
  void $setLineStyle(int lineIndex) {
    final map = $styleMap![lineIndex]!;
    super.$setLineStyle(map.line);
  }

  /// Wraps text using the 'width' property of Textbox. First this function
  /// splits text on newlines, so we preserve newlines entered by the user.
  /// Then it wraps each line using the width of the Textbox by calling
  /// _wrapLine().
  /// @param {Array} lines The string array of text that is split into lines
  /// @param {Number} desiredWidth width you want to wrap to
  /// @returns {Array} Array of lines
  List<List<String>> $wrapText(List<String> lines, double desiredWidth) {
    isWrapping = true;
    // extract all thewords and the widths to optimally wrap lines.
    final data = getGraphemeDataForRender(lines);
    final wrapped = <List<String>>[];
    for (var i = 0; i < data.wordsData.length; i++) {
      wrapped.addAll($wrapLine(i, desiredWidth, data));
    }
    isWrapping = false;
    return wrapped;
  }

  /// For each line of text terminated by an hard line stop,
  /// measure each word width and extract the largest word from all.
  /// The returned words here are the one that at the end will be rendered.
  /// @param {string[]} lines the lines we need to measure
  ///
  GraphemeData getGraphemeDataForRender(List<String> lines) {
    final splitByGrapheme = this.splitByGrapheme,
        infix = splitByGrapheme ? '' : ' ';

    double largestWordWidth = 0;

    final data = <List<GraphemeWordData>>[];
    for (var lineIndex = 0; lineIndex < lines.length; lineIndex++) {
      final line = lines[lineIndex];
      var offset = 0;
      final wordsOrGraphemes =
          splitByGrapheme ? graphemeSplit(line) : wordSplit(line);

      if (wordsOrGraphemes.isEmpty) {
        data.add(<GraphemeWordData>[(word: <String>[], width: 0)]);
        continue;
      }

      data.add(wordsOrGraphemes.map((word) {
        // if using splitByGrapheme words are already in graphemes.
        final graphemeArray =
            splitByGrapheme ? <String>[word] : graphemeSplit(word);
        final width = $measureWord(graphemeArray, lineIndex, offset);
        largestWordWidth = math.max(width, largestWordWidth);
        offset += graphemeArray.length + infix.length;
        return (word: graphemeArray, width: width);
      }).toList());
    }

    return GraphemeData(
      wordsData: data,
      largestWordWidth: largestWordWidth,
    );
  }

  /// Helper function to measure a string of text, given its lineIndex and charIndex offset
  /// It gets called when charBounds are not available yet.
  /// Override if necessary
  /// Use with {@link Textbox#wordSplit}
  ///
  /// @param {CanvasRenderingContext2D} ctx
  /// @param {String} text
  /// @param {number} lineIndex
  /// @param {number} charOffset
  /// @returns {number}
  double $measureWord(List<String> word, int lineIndex, [int charOffset = 0]) {
    double width = 0;
    String? prevGrapheme;
    const skipLeft = true;
    for (var i = 0, len = word.length; i < len; i++) {
      final box = $getGraphemeBox(
        word[i],
        lineIndex,
        i + charOffset,
        prevGrapheme,
        skipLeft,
      );
      width += box.kernedWidth;
      prevGrapheme = word[i];
    }
    return width;
  }

  /// Override this method to customize word splitting
  /// Use with {@link Textbox#_measureWord}
  /// @param {string} value
  /// @returns {string[]} array of words
  List<String> wordSplit(String value) {
    return value.split($wordJoiners);
  }

  /// Wraps a line of text using the width of the Textbox as desiredWidth
  /// and leveraging the known width o words from GraphemeData
  /// @private
  /// @param {Number} lineIndex
  /// @param {Number} desiredWidth width you want to wrap the line to
  /// @param {GraphemeData} graphemeData an object containing all the lines' words width.
  /// @param {Number} reservedSpace space to remove from wrapping for custom functionalities
  /// @returns {Array} Array of line(s) into which the given text is wrapped
  /// to.
  List<List<String>> $wrapLine(
    int lineIndex,
    double desiredWidth,
    GraphemeData graphemeData, [
    double reservedSpace = 0,
  ]) {
    final largestWordWidth = graphemeData.largestWordWidth,
        wordsData = graphemeData.wordsData;
    final additionalSpace = $getWidthOfCharSpacing(),
        splitByGrapheme = this.splitByGrapheme,
        graphemeLines = <List<String>>[],
        infix = splitByGrapheme ? '' : ' ';

    double lineWidth = 0;
    var line = <String>[];
    // spaces in different languages?
    var offset = 0;
    double infixWidth = 0;
    var lineJustStarted = true;

    desiredWidth -= reservedSpace;

    final maxWidth = math.max(
      desiredWidth,
      math.max(largestWordWidth, dynamicMinWidth),
    );
    // layout words
    final data = wordsData[lineIndex];
    int i;
    for (i = 0; i < data.length; i++) {
      final word = data[i].word, wordWidth = data[i].width;
      offset += word.length;

      lineWidth += infixWidth + wordWidth - additionalSpace;
      if (lineWidth > maxWidth && !lineJustStarted) {
        graphemeLines.add(line);
        line = <String>[];
        lineWidth = wordWidth;
        lineJustStarted = true;
      } else {
        lineWidth += additionalSpace;
      }

      if (!lineJustStarted && !splitByGrapheme) {
        line.add(infix);
      }
      line = <String>[...line, ...word];

      infixWidth = splitByGrapheme
          ? 0
          : $measureWord(<String>[infix], lineIndex, offset);
      offset++;
      lineJustStarted = false;
    }

    if (i != 0) {
      graphemeLines.add(line);
    }

    // TODO: this code is probably not necessary anymore.
    // it can be moved out of this function since largestWordWidth is now
    // known in advance
    if (largestWordWidth + reservedSpace > dynamicMinWidth) {
      dynamicMinWidth = largestWordWidth - additionalSpace + reservedSpace;
    }
    return graphemeLines;
  }

  /// Detect if the text line is ended with an hard break
  /// text and itext do not have wrapping, return false
  /// @param {Number} lineIndex text to split
  /// @return {Boolean}
  @override
  bool isEndOfWrapping(int lineIndex) {
    final styleMap = $styleMap!;
    if (styleMap[lineIndex + 1] == null) {
      // is last line, return true;
      return true;
    }
    if (styleMap[lineIndex + 1]!.line != styleMap[lineIndex]!.line) {
      // this is last line before a line break, return true;
      return true;
    }
    return false;
  }

  /// Detect if a line has a linebreak and so we need to account for it when moving
  /// and counting style.
  /// This is important only for splitByGrapheme at the end of wrapping.
  /// If we are not wrapping the offset is always 1
  /// @return Number
  @override
  int missingNewlineOffset(int lineIndex, [bool skipWrapping = false]) {
    if (splitByGrapheme && !skipWrapping) {
      return isEndOfWrapping(lineIndex) ? 1 : 0;
    }
    return 1;
  }

  /// Gets lines of text to render in the Textbox. This function calculates
  /// text wrapping on the fly every time it is called.
  /// @param {String} text text to split
  /// @returns {Array} Array of lines in the Textbox.
  /// @override
  @override
  TextLinesInfo $splitTextIntoLines(String text) {
    final newText = super.$splitTextIntoLines(text),
        graphemeLines = $wrapText(newText.lines, width),
        lines = List<String>.filled(graphemeLines.length, '');
    for (var i = 0; i < graphemeLines.length; i++) {
      lines[i] = graphemeLines[i].join('');
    }
    newText.lines = lines;
    newText.graphemeLines = graphemeLines;
    return newText;
  }

  double getMinWidth() {
    return math.max(minWidth, dynamicMinWidth);
  }

  @override
  void $removeExtraneousStyles() {
    final linesToKeep = <int, bool>{};
    final styleMap = $styleMap;
    if (styleMap != null) {
      for (final propNumber in sortedIntKeys(styleMap)) {
        // JS: `if (this._textLines[propNumber])` (an array is always truthy)
        if (propNumber >= 0 && propNumber < $textLines.length) {
          final lineIndex = styleMap[propNumber]!.line;
          linesToKeep[lineIndex] = true;
        }
      }
    }
    for (final prop in sortedIntKeys(styles)) {
      if (!linesToKeep.containsKey(prop)) {
        styles.remove(prop);
      }
    }
  }

  /// Returns object representation of an instance
  /// @param {Array} [propertiesToInclude] Any properties that you might want to additionally include in the output
  /// @return {Object} object representation of an instance
  @override
  Map<String, dynamic> toObject(
      [List<String> propertiesToInclude = const <String>[]]) {
    return super.toObject(<String>[
      'minWidth',
      'splitByGrapheme',
      ...propertiesToInclude,
    ]);
  }

  /// Returns Textbox instance from an object representation
  /// (TS: inherited `FabricText.fromObject` with `this === Textbox`).
  static Future<Textbox> fromObject(Map<String, dynamic> object,
      [Map<String, dynamic>? options]) {
    return BaseFabricObject.$fromObject<Textbox>(
      FabricText.prepareStylesForFromObject(object),
      options: options,
      extraParam: 'text',
      createWithExtra: (text, opts) => Textbox('${text ?? ''}', opts),
    );
  }
}
