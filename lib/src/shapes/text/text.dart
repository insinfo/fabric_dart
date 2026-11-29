// Port of fabric.js `src/shapes/Text/Text.ts`.
// ignore_for_file: non_constant_identifier_names

import 'dart:js_interop';
import 'dart:math' as math;

import 'package:web/web.dart' as web;

import '../../cache.dart';
import '../../common_methods.dart';
import '../../constants.dart';
import '../../env/index.dart';
import '../../gradient/gradient.dart';
import '../../parser/attributes.dart';
import '../../parser/parse_attributes.dart';
import '../../parser/typedefs.dart';
import '../../pattern/pattern.dart';
import '../../typedefs.dart';
import '../../util/internals/js_compat.dart';
import '../../util/internals/normalize_white_space.dart';
import '../../util/lang_string.dart' as lang_string;
import '../../util/misc/dom.dart';
import '../../util/misc/text_styles.dart';
import '../../util/path/index.dart';
import '../object/fabric_object.dart';
import '../object/object.dart';
import '../path.dart';
import 'constants.dart' hide textLayoutProperties;
import 'constants.dart' as text_constants show textLayoutProperties;
import 'styled_text.dart';
import 'text_svg_export_mixin.dart';

web.CanvasRenderingContext2D? _measuringContext;
web.Document? _measuringContextDocument;

/// Return a context for measurement of text string.
/// if created it gets stored for reuse
web.CanvasRenderingContext2D _getMeasuringContext() {
  final fabricDocument = getFabricDocument();
  if (_measuringContext == null ||
      _measuringContextDocument != fabricDocument) {
    final canvas = createCanvasElementFor(TSize(width: 0, height: 0));
    _measuringContext =
        canvas.getContext('2d') as web.CanvasRenderingContext2D?;
    _measuringContextDocument = fabricDocument;
  }
  return _measuringContext!;
}

/// `'left' | 'right'`
typedef TPathSide = String;

/// `'baseline' | 'center' | 'ascender' | 'descender'`
typedef TPathAlign = String;

/// `'left' | 'center' | 'right' | 'justify' | 'justify-left' | 'justify-center' | 'justify-right'`
typedef TextAlign = String;

/// `'' | 'normal' | 'italic' | 'oblique'`
typedef FontStyle = String;

/// TS: `TextLinesInfo`
class TextLinesInfo {
  TextLinesInfo({
    required this.lines,
    required this.graphemeLines,
    required this.graphemeText,
    required this.$unwrappedLines,
  });

  List<String> lines;
  List<List<String>> graphemeLines;
  List<String> graphemeText;

  /// TS: `_unwrappedLines`
  List<List<String>> $unwrappedLines;
}

/// Measure and return the info of a single grapheme.
/// needs the the info of previous graphemes already filled
/// Override to customize measuring
class GraphemeBBox {
  GraphemeBBox({
    required this.width,
    required this.height,
    required this.kernedWidth,
    required this.left,
    required this.deltaY,
    this.renderLeft,
    this.renderTop,
    this.angle,
  });

  double width;
  double height;
  double kernedWidth;
  double left;
  double deltaY;
  double? renderLeft;
  double? renderTop;
  double? angle;

  Map<String, dynamic> toMap() => <String, dynamic>{
        'width': width,
        'height': height,
        'kernedWidth': kernedWidth,
        'left': left,
        'deltaY': deltaY,
        if (renderLeft != null) 'renderLeft': renderLeft,
        if (renderTop != null) 'renderTop': renderTop,
        if (angle != null) 'angle': angle,
      };

  @override
  String toString() => 'GraphemeBBox(${toMap()})';
}

/// TS: `{ width: number; kernedWidth: number }` returned by `_measureChar`.
class TextCharMeasure {
  TextCharMeasure({required this.width, required this.kernedWidth});

  double width;
  double kernedWidth;
}

/// TS: `{ width: number; numOfSpaces: number }` returned by `measureLine`.
class TextLineMeasure {
  TextLineMeasure({required this.width, required this.numOfSpaces});

  double width;
  int numOfSpaces;
}

/// Dart-only helper: JS sparse array read (`arr[i]`, `undefined` when out of range).
T? _at<T>(List<T?> list, int index) =>
    index >= 0 && index < list.length ? list[index] : null;

/// Dart-only helper: JS sparse array write (`arr[i] = v`, grows the array).
void _put<T>(List<T?> list, int index, T value) {
  while (list.length <= index) {
    list.add(null);
  }
  list[index] = value;
}

/// Dart-only helper: JS string conversion of a value used in a CSS/font string.
String _jsString(Object? value) =>
    value is num ? jsNumberToString(value) : '$value';

/// Dart-only helper: assigns a JS-ish style value (String, CanvasGradient,
/// CanvasPattern) to `ctx.fillStyle`.
void _setCtxFillStyle(web.CanvasRenderingContext2D ctx, Object? value) {
  if (value == null) return;
  if (value is String) {
    ctx.fillStyle = value.toJS;
  } else if (value is JSAny) {
    ctx.fillStyle = value;
  }
}

/// Text class
/// @see {@link http://fabric5.fabricjs.com/fabric-intro-part-2#text}
class FabricText extends StyledText with TextSVGExportMixin {
  /// Properties that requires a text layout recalculation when changed
  /// @type string[]
  /// @protected
  static List<String> textLayoutProperties =
      text_constants.textLayoutProperties;

  /// TS: `(this.constructor as typeof FabricText).textLayoutProperties`
  List<String> get constructorTextLayoutProperties =>
      FabricText.textLayoutProperties;

  /// @private
  RegExp $reNewline = reNewline;

  /// Use this regular expression to filter for whitespaces that is not a new line.
  /// Mostly used when text is 'justify' aligned.
  /// @private
  RegExp $reSpacesAndTabs = RegExp(r'[ \t\r]');

  /// Use this regular expression to filter for whitespace that is not a new line.
  /// Mostly used when text is 'justify' aligned.
  /// @private
  RegExp $reSpaceAndTab = RegExp(r'[ \t\r]');

  /// Use this regular expression to filter consecutive groups of non spaces.
  /// Mostly used when text is 'justify' aligned.
  /// @private
  RegExp $reWords = RegExp(r'\S+');

  String text = '';

  /// Font size (in pixels)
  /// @type Number
  double fontSize = 40;

  /// Font weight (e.g. bold, normal, 400, 600, 800)
  /// @type {(Number|String)}
  Object fontWeight = NORMAL;

  /// Font family
  /// @type String
  String fontFamily = 'Times New Roman';

  /// Text decoration underline.
  /// @type Boolean
  bool underline = false;

  /// Text decoration overline.
  /// @type Boolean
  bool overline = false;

  /// Text decoration linethrough.
  /// @type Boolean
  bool linethrough = false;

  /// Text alignment. Possible values: "left", "center", "right", "justify",
  /// "justify-left", "justify-center" or "justify-right".
  /// @type TextAlign
  TextAlign textAlign = LEFT;

  /// Font style . Possible values: "", "normal", "italic" or "oblique".
  /// @type FontStyle
  FontStyle fontStyle = NORMAL;

  /// Line height
  /// @type Number
  double lineHeight = 1.16;

  /// Superscript schema object (minimum overlap)
  /// keys: `size` (fontSize factor, default 0.6),
  /// `baseline` (baseline-shift factor (upwards), default -0.35)
  Map<String, double> superscript = <String, double>{
    'size': 0.6,
    'baseline': -0.35,
  };

  /// Subscript schema object (minimum overlap)
  /// keys: `size` (fontSize factor, default 0.6),
  /// `baseline` (baseline-shift factor (downwards), default 0.11)
  Map<String, double> subscript = <String, double>{
    'size': 0.6,
    'baseline': 0.11,
  };

  /// Background color of text lines
  /// @type String
  String? textBackgroundColor = '';

  @override
  TextStyle styles = <int, Map<int, TextStyleDeclaration>>{};

  /// Path that the text should follow.
  /// since 4.6.0 the path will be drawn automatically.
  /// if you want to make the path visible, give it a stroke and strokeWidth or fill value
  /// if you want it to be hidden, assign visible = false to the path.
  /// This feature is in BETA, and SVG import/export is not yet supported.
  /// @type Path
  /// @example
  /// const textPath = new Text('Text on a path', {
  ///     top: 150,
  ///     left: 150,
  ///     textAlign: 'center',
  ///     charSpacing: -50,
  ///     path: new Path('M 0 0 C 50 -100 150 -100 200 0', {
  ///         strokeWidth: 1,
  ///         visible: false
  ///     }),
  ///     pathSide: 'left',
  ///     pathStartOffset: 0
  /// });
  Path? path;

  /// The text decoration thickness for underline, overline and strikethrough
  /// The thickness is expressed in thousandths of fontSize ( em ).
  /// The original value was 1/15 that translates to 66.6667 thousandths.
  /// The choice of unit of measure is to align with charSpacing.
  /// You can slim the thickness without issues, while large underline or overline may end up
  /// outside the bounding box of the text. In order to fix that a bigger refactor of the code
  /// is needed and is out of scope for now. If you need such large overline on the first line
  /// of text or large underline on the last line of text, consider disabling caching as a
  /// workaround
  /// @default 66.667
  double textDecorationThickness = 66.667;

  /// Optional text decoration color for underline, overline and strikethrough.
  /// When undefined, decoration color falls back to the text fill color.
  /// This feature is not really supported by anything else than svg 2 specs with css3 support.
  /// Chrome does not support this, nor firefox apparently.
  String? textDecorationColor;

  /// Offset amount for text path starting position
  /// Only used when text has a path
  double pathStartOffset = 0;

  /// Which side of the path the text should be drawn on.
  /// Only used when text has a path
  /// @type {TPathSide} 'left|right'
  TPathSide pathSide = LEFT;

  /// How text is aligned to the path. This property determines
  /// the perpendicular position of each character relative to the path.
  /// (one of "baseline", "center", "ascender", "descender")
  /// This feature is in BETA, and its behavior may change
  /// @type TPathAlign
  TPathAlign pathAlign = 'baseline';

  /// @private
  double $fontSizeFraction = 0.222;

  /// @private
  /// keys: `underline`, `linethrough`, `overline`
  Map<String, double> offsets = <String, double>{
    'underline': 0.1,
    'linethrough': -0.28167,
    'overline': -0.81333,
  };

  /// Text Line proportion to font Size (in pixels)
  /// @type Number
  double $fontSizeMult = 1.13;

  /// additional space between characters
  /// expressed in thousands of em unit
  /// @type Number
  double charSpacing = 0;

  /// Baseline shift, styles only, keep at 0 for the main text object
  /// @type {Number}
  double deltaY = 0;

  /// WARNING: EXPERIMENTAL. NOT SUPPORTED YET
  /// determine the direction of the text.
  /// This has to be set manually together with textAlign and originX for proper
  /// experience.
  /// some interesting link for the future
  /// https://www.w3.org/International/questions/qa-bidi-unicode-controls
  /// @since 4.5.0
  /// @type {CanvasDirection} 'ltr|rtl'
  String direction = LTR;

  /// contains characters bounding boxes
  /// This variable is considered to be protected.
  /// But for how mixins are implemented right now, we can't leave it private
  /// @protected
  List<List<GraphemeBBox>?> $$charBounds = <List<GraphemeBBox>?>[];

  /// use this size when measuring text. To avoid IE11 rounding errors
  /// @type {Number}
  /// @readonly
  /// @private
  double CACHE_FONT_SIZE = 400;

  /// contains the min text width to avoid getting 0
  /// @type {Number}
  double MIN_TEXT_WIDTH = 2;

  /// contains the the text of the object, divided in lines as they are displayed
  /// on screen. Wrapping will divide the text independently of line breaks
  /// @type {string[]}
  List<String> textLines = <String>[];

  /// same as textlines, but each line is an array of graphemes as split by splitByGrapheme
  /// @type {string[]}
  List<List<String>> _textLinesStore = <List<String>>[];

  @override
  List<List<String>> get $textLines => _textLinesStore;
  set $textLines(List<List<String>> value) => _textLinesStore = value;

  List<List<String>> $unwrappedTextLines = <List<String>>[];
  List<String> $text = <String>[];

  /// PORT NOTE: declared (but not initialized) on FabricText in TS, given a
  /// default by IText. `0` behaves like `undefined` in `initDimensions`.
  double cursorWidth = 0;
  List<double?> $$lineHeights = <double?>[];
  List<double?> $$lineWidths = <double?>[];
  bool? initialized;

  static List<String> cacheProperties = [
    ...FabricObject.cacheProperties,
    ...additionalProps,
  ];
  @override
  List<String> get constructorCacheProperties => FabricText.cacheProperties;

  static Map<String, dynamic> ownDefaults = textDefaultValues;

  static const String classType = 'Text';
  @override
  String get constructorType => classType;

  static Map<String, dynamic> getDefaults() => {
        ...FabricObject.getDefaults(),
        ...FabricText.ownDefaults,
      };
  @override
  Map<String, dynamic> constructorGetDefaults() => FabricText.getDefaults();

  FabricText(String text, [Map<String, dynamic>? options]) : super() {
    assign(FabricText.ownDefaults);
    setOptions(options);
    // PORT NOTE: `if (!this.styles) this.styles = {}` — `styles` is never null in Dart.
    this.text = text;
    initialized = true;
    if (path != null) {
      setPathInfo();
    }
    initDimensions();
    setCoords();
  }

  @override
  Object? getProperty(String key) {
    switch (key) {
      case '_reNewline':
        return $reNewline;
      case '_reSpacesAndTabs':
        return $reSpacesAndTabs;
      case '_reSpaceAndTab':
        return $reSpaceAndTab;
      case '_reWords':
        return $reWords;
      case 'text':
        return text;
      case 'fontSize':
        return fontSize;
      case 'fontWeight':
        return fontWeight;
      case 'fontFamily':
        return fontFamily;
      case 'underline':
        return underline;
      case 'overline':
        return overline;
      case 'linethrough':
        return linethrough;
      case 'textAlign':
        return textAlign;
      case 'fontStyle':
        return fontStyle;
      case 'lineHeight':
        return lineHeight;
      case 'superscript':
        return superscript;
      case 'subscript':
        return subscript;
      case 'textBackgroundColor':
        return textBackgroundColor;
      case 'styles':
        return styles;
      case 'path':
        return path;
      case TEXT_DECORATION_THICKNESS:
        return textDecorationThickness;
      case TEXT_DECORATION_COLOR:
        return textDecorationColor;
      case 'pathStartOffset':
        return pathStartOffset;
      case 'pathSide':
        return pathSide;
      case 'pathAlign':
        return pathAlign;
      case '_fontSizeFraction':
        return $fontSizeFraction;
      case 'offsets':
        return offsets;
      case '_fontSizeMult':
        return $fontSizeMult;
      case 'charSpacing':
        return charSpacing;
      case 'deltaY':
        return deltaY;
      case 'direction':
        return direction;
      case '__charBounds':
        return $$charBounds;
      case 'CACHE_FONT_SIZE':
        return CACHE_FONT_SIZE;
      case 'MIN_TEXT_WIDTH':
        return MIN_TEXT_WIDTH;
      case 'textLines':
        return textLines;
      case '_textLines':
        return $textLines;
      case '_unwrappedTextLines':
        return $unwrappedTextLines;
      case '_text':
        return $text;
      case 'cursorWidth':
        return cursorWidth;
      case '__lineHeights':
        return $$lineHeights;
      case '__lineWidths':
        return $$lineWidths;
      case 'initialized':
        return initialized;
      default:
        return super.getProperty(key);
    }
  }

  static Map<String, double> _toDoubleMap(Object? value) {
    if (value is Map<String, double>) return value;
    if (value is Map) {
      return <String, double>{
        for (final e in value.entries) '${e.key}': toDouble(e.value),
      };
    }
    return <String, double>{};
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case '_reNewline':
        $reNewline = value as RegExp;
        break;
      case '_reSpacesAndTabs':
        $reSpacesAndTabs = value as RegExp;
        break;
      case '_reSpaceAndTab':
        $reSpaceAndTab = value as RegExp;
        break;
      case '_reWords':
        $reWords = value as RegExp;
        break;
      case 'text':
        text = value == null ? '' : '$value';
        break;
      case 'fontSize':
        fontSize = toDouble(value);
        break;
      case 'fontWeight':
        fontWeight = value ?? NORMAL;
        break;
      case 'fontFamily':
        fontFamily = value == null ? '' : '$value';
        break;
      case 'underline':
        underline = jsTruthy(value);
        break;
      case 'overline':
        overline = jsTruthy(value);
        break;
      case 'linethrough':
        linethrough = jsTruthy(value);
        break;
      case 'textAlign':
        textAlign = value == null ? LEFT : '$value';
        break;
      case 'fontStyle':
        fontStyle = value == null ? '' : '$value';
        break;
      case 'lineHeight':
        lineHeight = toDouble(value);
        break;
      case 'superscript':
        superscript = _toDoubleMap(value);
        break;
      case 'subscript':
        subscript = _toDoubleMap(value);
        break;
      case 'textBackgroundColor':
        textBackgroundColor = value?.toString();
        break;
      case 'styles':
        styles = toTextStyle(value);
        break;
      case 'path':
        // PORT NOTE: legacy JSON may carry a falsy non-Path value
        // (e.g. `"path": ""`); JS keeps it and treats it as "no path".
        path = value is Path ? value : null;
        break;
      case TEXT_DECORATION_THICKNESS:
        textDecorationThickness = toDouble(value);
        break;
      case TEXT_DECORATION_COLOR:
        textDecorationColor = value?.toString();
        break;
      case 'pathStartOffset':
        pathStartOffset = toDouble(value);
        break;
      case 'pathSide':
        pathSide = value == null ? LEFT : '$value';
        break;
      case 'pathAlign':
        pathAlign = value == null ? 'baseline' : '$value';
        break;
      case '_fontSizeFraction':
        $fontSizeFraction = toDouble(value);
        break;
      case 'offsets':
        offsets = _toDoubleMap(value);
        break;
      case '_fontSizeMult':
        $fontSizeMult = toDouble(value);
        break;
      case 'charSpacing':
        charSpacing = toDouble(value);
        break;
      case 'deltaY':
        deltaY = toDouble(value);
        break;
      case 'direction':
        direction = value == null ? LTR : '$value';
        break;
      case '__charBounds':
        $$charBounds = (value as List).cast<List<GraphemeBBox>?>();
        break;
      case 'CACHE_FONT_SIZE':
        CACHE_FONT_SIZE = toDouble(value);
        break;
      case 'MIN_TEXT_WIDTH':
        MIN_TEXT_WIDTH = toDouble(value);
        break;
      case 'textLines':
        textLines = (value as List).cast<String>();
        break;
      case '_textLines':
        $textLines = (value as List).cast<List<String>>();
        break;
      case '_unwrappedTextLines':
        $unwrappedTextLines = (value as List).cast<List<String>>();
        break;
      case '_text':
        $text = (value as List).cast<String>();
        break;
      case 'cursorWidth':
        cursorWidth = toDouble(value);
        break;
      case '__lineHeights':
        $$lineHeights = (value as List).cast<double?>();
        break;
      case '__lineWidths':
        $$lineWidths = (value as List).cast<double?>();
        break;
      case 'initialized':
        initialized = value as bool?;
        break;
      default:
        super.setProperty(key, value);
    }
  }

  /// If text has a path, it will add the extra information needed
  /// for path and text calculations
  void setPathInfo() {
    final path = this.path;
    if (path != null) {
      path.segmentsInfo = getPathSegmentsInfo(path.path);
    }
  }

  /// @private
  /// Divides text into lines of text and lines of graphemes.
  TextLinesInfo $splitText() {
    final newLines = $splitTextIntoLines(text);
    textLines = newLines.lines;
    $textLines = newLines.graphemeLines;
    $unwrappedTextLines = newLines.$unwrappedLines;
    $text = newLines.graphemeText;
    return newLines;
  }

  /// Initialize or update text dimensions.
  /// Updates this.width and this.height with the proper values.
  /// Does not return dimensions.
  void initDimensions() {
    $splitText();
    $clearCache();
    dirty = true;
    if (path != null) {
      width = path!.width;
      height = path!.height;
    } else {
      final textWidth = calcTextWidth();
      width = jsTruthy(textWidth)
          ? textWidth
          : (jsTruthy(cursorWidth) ? cursorWidth : MIN_TEXT_WIDTH);
      height = calcTextHeight();
    }
    if (textAlign.contains(JUSTIFY)) {
      // once text is measured we need to make space fatter to make justified text.
      enlargeSpaces();
    }
  }

  /// Enlarge space boxes and shift the others
  void enlargeSpaces() {
    double diffSpace, currentLineWidth, accumulatedSpace;
    int numberOfSpaces;
    List<String> line;
    GraphemeBBox charBound;
    for (var i = 0, len = $textLines.length; i < len; i++) {
      if (textAlign != JUSTIFY && (i == len - 1 || isEndOfWrapping(i))) {
        continue;
      }
      accumulatedSpace = 0;
      line = $textLines[i];
      currentLineWidth = getLineWidth(i);
      if (currentLineWidth < width) {
        final spaces = $reSpacesAndTabs.allMatches(textLines[i]).length;
        if (spaces == 0) {
          continue;
        }
        numberOfSpaces = spaces;
        diffSpace = (width - currentLineWidth) / numberOfSpaces;
        for (var j = 0; j <= line.length; j++) {
          charBound = $$charBounds[i]![j];
          if (j < line.length && $reSpaceAndTab.hasMatch(line[j])) {
            charBound.width += diffSpace;
            charBound.kernedWidth += diffSpace;
            charBound.left += accumulatedSpace;
            accumulatedSpace += diffSpace;
          } else {
            charBound.left += accumulatedSpace;
          }
        }
      }
    }
  }

  /// Detect if the text line is ended with an hard break
  /// text and itext do not have wrapping, return false
  /// @return {Boolean}
  bool isEndOfWrapping(int lineIndex) {
    return lineIndex == $textLines.length - 1;
  }

  /// Detect if a line has a linebreak and so we need to account for it when moving
  /// and counting style.
  /// It return always 1 for text and Itext. Textbox has its own implementation
  /// @return Number
  int missingNewlineOffset(int lineIndex, [bool skipWrapping = false]) {
    return 1;
  }

  /// Returns 2d representation (lineIndex and charIndex) of cursor
  /// @param {Number} selectionStart
  /// @param {Boolean} [skipWrapping] consider the location for unwrapped lines. useful to manage styles.
  @override
  CursorLocation get2DCursorLocation(int selectionStart,
      [bool skipWrapping = false]) {
    final lines = skipWrapping ? $unwrappedTextLines : $textLines;
    int i;
    for (i = 0; i < lines.length; i++) {
      if (selectionStart <= lines[i].length) {
        return CursorLocation(lineIndex: i, charIndex: selectionStart);
      }
      selectionStart -= lines[i].length + missingNewlineOffset(i, skipWrapping);
    }
    return CursorLocation(
      lineIndex: i - 1,
      charIndex: lines[i - 1].length < selectionStart
          ? lines[i - 1].length
          : selectionStart,
    );
  }

  /// Returns string representation of an instance
  /// @return {String} String representation of text object
  @override
  String toString() {
    return '#<Text (${complexity()}): { "text": "$text", "fontFamily": "$fontFamily" }>';
  }

  /// Return the dimension and the zoom level needed to create a cache canvas
  /// big enough to host the object to be cached.
  /// @private
  /// @param {Object} dim.x width of object to be cached
  /// @param {Object} dim.y height of object to be cached
  /// @return {Object}.width width of canvas
  /// @return {Object}.height height of canvas
  /// @return {Object}.zoomX zoomX zoom value to unscale the canvas before drawing cache
  /// @return {Object}.zoomY zoomY zoom value to unscale the canvas before drawing cache
  @override
  TCacheCanvasDimensions $getCacheCanvasDimensions() {
    final dims = super.$getCacheCanvasDimensions();
    final fontSize = this.fontSize;
    dims.width += fontSize * dims.zoomX;
    dims.height += fontSize * dims.zoomY;
    return dims;
  }

  /// Decorations clear the shadow from the context once drawn, so glyphs painted
  /// after them would cast none: render through a cache so everything casts it.
  @override
  bool needsItsOwnCache() {
    return super.needsItsOwnCache() ||
        (shadow != null &&
            (underline ||
                overline ||
                linethrough ||
                styleHas('underline') ||
                styleHas('overline') ||
                styleHas('linethrough')));
  }

  /// @private
  /// @param {CanvasRenderingContext2D} ctx Context to render on
  @override
  void $render(web.CanvasRenderingContext2D ctx) {
    final path = this.path;
    if (path != null && !path.isNotVisible()) {
      path.$render(ctx);
    }
    $setTextStyles(ctx);
    $renderTextLinesBackground(ctx);
    $renderTextDecoration(ctx, 'underline');
    $renderText(ctx);
    $renderTextDecoration(ctx, 'overline');
    $renderTextDecoration(ctx, 'linethrough');
  }

  /// @private
  /// @param {CanvasRenderingContext2D} ctx Context to render on
  void $renderText(web.CanvasRenderingContext2D ctx) {
    if (paintFirst == STROKE) {
      $renderTextStroke(ctx);
      $renderTextFill(ctx);
    } else {
      $renderTextFill(ctx);
      $renderTextStroke(ctx);
    }
  }

  /// Set the font parameter of the context with the object properties or with charStyle
  /// @private
  /// @param {CanvasRenderingContext2D} ctx Context to render on
  /// @param {Object} [charStyle] object with font style properties
  /// @param {String} [charStyle.fontFamily] Font Family
  /// @param {Number} [charStyle.fontSize] Font size in pixels. ( without px suffix )
  /// @param {String} [charStyle.fontWeight] Font weight
  /// @param {String} [charStyle.fontStyle] Font style (italic|normal)
  void $setTextStyles(web.CanvasRenderingContext2D ctx,
      [TextStyleDeclaration? charStyle, bool forMeasuring = false]) {
    ctx.textBaseline = 'alphabetic';
    if (path != null) {
      switch (pathAlign) {
        case CENTER:
          ctx.textBaseline = 'middle';
          break;
        case 'ascender':
          ctx.textBaseline = TOP;
          break;
        case 'descender':
          ctx.textBaseline = BOTTOM;
          break;
      }
    }
    ctx.font = $getFontDeclaration(charStyle, forMeasuring);
  }

  /// calculate and return the text Width measuring each line.
  /// @private
  /// @param {CanvasRenderingContext2D} ctx Context to render on
  /// @return {Number} Maximum width of Text object
  double calcTextWidth() {
    var maxWidth = getLineWidth(0);

    for (var i = 1, len = $textLines.length; i < len; i++) {
      final currentLineWidth = getLineWidth(i);
      if (currentLineWidth > maxWidth) {
        maxWidth = currentLineWidth;
      }
    }
    return maxWidth;
  }

  /// @private
  /// @param {String} method Method name ("fillText" or "strokeText")
  /// @param {CanvasRenderingContext2D} ctx Context to render on
  /// @param {String} line Text to render
  /// @param {Number} left Left position of text
  /// @param {Number} top Top position of text
  /// @param {Number} lineIndex Index of a line in a text
  void $renderTextLine(String method, web.CanvasRenderingContext2D ctx,
      List<String> line, double left, double top, int lineIndex) {
    $renderChars(method, ctx, line, left, top, lineIndex);
  }

  /// Renders the text background for lines, taking care of style
  /// @private
  /// @param {CanvasRenderingContext2D} ctx Context to render on
  void $renderTextLinesBackground(web.CanvasRenderingContext2D ctx) {
    if (!jsTruthy(textBackgroundColor) && !styleHas('textBackgroundColor')) {
      return;
    }
    final originalFill = ctx.fillStyle,
        leftOffset = $getLeftOffset(),
        charSpacing = $getWidthOfCharSpacing();
    var lineTopOffset = $getTopOffset();

    for (var i = 0, len = $textLines.length; i < len; i++) {
      final heightOfLine = getHeightOfLine(i);
      if (!jsTruthy(textBackgroundColor) &&
          !styleHas('textBackgroundColor', i)) {
        lineTopOffset += heightOfLine;
        continue;
      }
      final jlen = $textLines[i].length;
      final lineLeftOffset = $getLineLeftOffset(i);
      double boxWidth = 0;
      double boxStart = 0;
      double drawStart;
      Object? currentColor;
      Object? lastColor = getValueOfPropertyAt(i, 0, 'textBackgroundColor');
      final bgHeight = getHeightOfLineImpl(i);
      for (var j = 0; j < jlen; j++) {
        // at this point charbox are either standard or full with pathInfo if there is a path.
        final charBox = $$charBounds[i]![j];
        currentColor = getValueOfPropertyAt(i, j, 'textBackgroundColor');
        if (path != null) {
          ctx.save();
          ctx.translate(charBox.renderLeft!, charBox.renderTop!);
          ctx.rotate(charBox.angle!);
          _setCtxFillStyle(ctx, currentColor);
          if (jsTruthy(currentColor)) {
            ctx.fillRect(
              -charBox.width / 2,
              -bgHeight * (1 - $fontSizeFraction),
              charBox.width,
              bgHeight,
            );
          }
          ctx.restore();
        } else if (currentColor == lastColor) {
          boxWidth += charBox.kernedWidth;
        } else {
          drawStart = leftOffset + lineLeftOffset + boxStart;
          if (direction == RTL) {
            drawStart = width - drawStart - boxWidth;
          }
          _setCtxFillStyle(ctx, lastColor);
          if (jsTruthy(lastColor)) {
            ctx.fillRect(drawStart, lineTopOffset, boxWidth, bgHeight);
          }
          boxStart = charBox.left;
          boxWidth = charBox.width;
          lastColor = currentColor;
        }
      }
      if (jsTruthy(currentColor) && path == null) {
        // the line width doesn't include the char spacing after the last char
        boxWidth -= charSpacing;
        drawStart = leftOffset + lineLeftOffset + boxStart;
        if (direction == RTL) {
          drawStart = width - drawStart - boxWidth;
        }
        _setCtxFillStyle(ctx, currentColor);
        ctx.fillRect(drawStart, lineTopOffset, boxWidth, bgHeight);
      }
      lineTopOffset += heightOfLine;
    }
    ctx.fillStyle = originalFill;
    // if there is text background color no
    // other shadows should be casted
    $removeShadow(ctx);
  }

  /// measure and return the width of a single character.
  /// possibly overridden to accommodate different measure logic or
  /// to hook some external lib for character measurement
  /// @private
  /// @param {String} _char, char to be measured
  /// @param {Object} charStyle style of char to be measured
  /// @param {String} [previousChar] previous char
  /// @param {Object} [prevCharStyle] style of previous char
  TextCharMeasure $measureChar(
    String char,
    CompleteTextStyleDeclaration charStyle,
    String? previousChar,
    Map<String, dynamic> prevCharStyle,
  ) {
    // JS truthiness: `undefined` and `''` are both falsy.
    final hasPreviousChar = previousChar != null && previousChar.isNotEmpty;
    final fontCache = cache.getFontCache(charStyle),
        fontDeclaration = $getFontDeclaration(charStyle),
        couple = hasPreviousChar ? previousChar + char : char,
        stylesAreEqual = hasPreviousChar &&
            fontDeclaration == $getFontDeclaration(prevCharStyle),
        fontMultiplier = toDouble(charStyle['fontSize']) / CACHE_FONT_SIZE;
    double? width, coupleWidth, previousWidth, kernedWidth;

    if (hasPreviousChar && fontCache.containsKey(previousChar)) {
      previousWidth = fontCache[previousChar];
    }
    if (fontCache.containsKey(char)) {
      kernedWidth = width = fontCache[char];
    }
    if (stylesAreEqual && fontCache.containsKey(couple)) {
      coupleWidth = fontCache[couple]!;
      kernedWidth = coupleWidth - previousWidth!;
    }
    if (width == null || previousWidth == null || coupleWidth == null) {
      final ctx = _getMeasuringContext();
      // send a TRUE to specify measuring font size CACHE_FONT_SIZE
      $setTextStyles(ctx, charStyle, true);
      if (width == null) {
        kernedWidth = width = ctx.measureText(char).width.toDouble();
        fontCache[char] = width;
      }
      if (previousWidth == null && stylesAreEqual) {
        previousWidth = ctx.measureText(previousChar).width.toDouble();
        fontCache[previousChar] = previousWidth;
      }
      if (stylesAreEqual && coupleWidth == null) {
        // we can measure the kerning couple and subtract the width of the previous character
        coupleWidth = ctx.measureText(couple).width.toDouble();
        fontCache[couple] = coupleWidth;
        // safe to use the non-null since if undefined we defined it before.
        kernedWidth = coupleWidth - previousWidth!;
      }
    }
    return TextCharMeasure(
      width: width * fontMultiplier,
      kernedWidth: kernedWidth! * fontMultiplier,
    );
  }

  /// Computes height of character at given position
  /// @param {Number} line the line index number
  /// @param {Number} _char the character index number
  /// @return {Number} fontSize of the character
  double getHeightOfChar(int line, int char) {
    return toDouble(getValueOfPropertyAt(line, char, 'fontSize'));
  }

  /// measure a text line measuring all characters.
  /// @param {Number} lineIndex line number
  TextLineMeasure measureLine(int lineIndex) {
    final lineInfo = $measureLine(lineIndex);
    if (charSpacing != 0) {
      lineInfo.width -= $getWidthOfCharSpacing();
    }
    if (lineInfo.width < 0) {
      lineInfo.width = 0;
    }
    return lineInfo;
  }

  /// measure every grapheme of a line, populating __charBounds
  /// @param {Number} lineIndex
  /// @return {Object} object.width total width of characters
  /// @return {Object} object.numOfSpaces length of chars that match this._reSpacesAndTabs
  TextLineMeasure $measureLine(int lineIndex) {
    double width = 0;
    String? prevGrapheme;
    GraphemeBBox? graphemeInfo;

    final reverse = pathSide == RIGHT,
        path = this.path,
        line = $textLines[lineIndex],
        llength = line.length,
        lineBounds = <GraphemeBBox>[];

    _put($$charBounds, lineIndex, lineBounds);
    for (var i = 0; i < llength; i++) {
      final grapheme = line[i];
      graphemeInfo = $getGraphemeBox(grapheme, lineIndex, i, prevGrapheme);
      lineBounds.add(graphemeInfo);
      width += graphemeInfo.kernedWidth;
      prevGrapheme = grapheme;
    }
    // this latest bound box represent the last character of the line
    // to simplify cursor handling in interactive mode.
    lineBounds.add(GraphemeBBox(
      left: graphemeInfo != null ? graphemeInfo.left + graphemeInfo.width : 0,
      width: 0,
      kernedWidth: 0,
      height: fontSize,
      deltaY: 0,
    ));
    if (path != null && path.segmentsInfo != null) {
      double positionInPath = 0;
      final totalPathLength = path.segmentsInfo!.last.length;
      switch (textAlign) {
        case LEFT:
          positionInPath = reverse ? totalPathLength - width : 0;
          break;
        case CENTER:
          positionInPath = (totalPathLength - width) / 2;
          break;
        case RIGHT:
          positionInPath = reverse ? 0 : totalPathLength - width;
          break;
        //todo - add support for justify
      }
      positionInPath += pathStartOffset * (reverse ? -1 : 1);
      for (var i = reverse ? llength - 1 : 0;
          reverse ? i >= 0 : i < llength;
          reverse ? i-- : i++) {
        graphemeInfo = lineBounds[i];
        if (positionInPath > totalPathLength) {
          positionInPath = jsMod(positionInPath, totalPathLength);
        } else if (positionInPath < 0) {
          positionInPath += totalPathLength;
        }
        // it would probably much faster to send all the grapheme position for a line
        // and calculate path position/angle at once.
        $setGraphemeOnPath(positionInPath, graphemeInfo);
        positionInPath += graphemeInfo.kernedWidth;
      }
    }
    return TextLineMeasure(width: width, numOfSpaces: 0);
  }

  /// Calculate the angle  and the left,top position of the char that follow a path.
  /// It appends it to graphemeInfo to be reused later at rendering
  /// @private
  /// @param {Number} positionInPath to be measured
  /// @param {GraphemeBBox} graphemeInfo current grapheme box information
  /// @param {Object} startingPoint position of the point
  void $setGraphemeOnPath(double positionInPath, GraphemeBBox graphemeInfo) {
    final centerPosition = positionInPath + graphemeInfo.kernedWidth / 2,
        path = this.path!;

    // we are at currentPositionOnPath. we want to know what point on the path is.
    final info = getPointOnPath(path.path, centerPosition, path.segmentsInfo)!;
    graphemeInfo.renderLeft = info.x - path.pathOffset.x;
    graphemeInfo.renderTop = info.y - path.pathOffset.y;
    graphemeInfo.angle = info.angle + (pathSide == RIGHT ? math.pi : 0);
  }

  ///
  /// @param {String} grapheme to be measured
  /// @param {Number} lineIndex index of the line where the char is
  /// @param {Number} charIndex position in the line
  /// @param {String} [prevGrapheme] character preceding the one to be measured
  /// @returns {GraphemeBBox} grapheme bbox
  GraphemeBBox $getGraphemeBox(
    String grapheme,
    int lineIndex,
    int charIndex, [
    String? prevGrapheme,
    bool skipLeft = false,
  ]) {
    final style = getCompleteStyleDeclaration(lineIndex, charIndex),
        prevStyle = (prevGrapheme != null && prevGrapheme.isNotEmpty)
            ? getCompleteStyleDeclaration(lineIndex, charIndex - 1)
            : <String, dynamic>{},
        info = $measureChar(grapheme, style, prevGrapheme, prevStyle);
    var kernedWidth = info.kernedWidth, width = info.width;
    double charSpacing;

    if (this.charSpacing != 0) {
      charSpacing = $getWidthOfCharSpacing();
      width += charSpacing;
      kernedWidth += charSpacing;
    }

    final box = GraphemeBBox(
      width: width,
      left: 0,
      height: toDouble(style['fontSize']),
      kernedWidth: kernedWidth,
      deltaY: toDouble(style['deltaY']),
    );
    if (charIndex > 0 && !skipLeft) {
      final previousBox = $$charBounds[lineIndex]![charIndex - 1];
      box.left =
          previousBox.left + previousBox.width + info.kernedWidth - info.width;
    }
    return box;
  }

  /// Calculate height of line at 'lineIndex',
  /// without the lineHeigth multiplication factor
  /// @private
  /// @param {Number} lineIndex index of line to calculate
  /// @return {Number}
  double getHeightOfLineImpl(int lineIndex) {
    final lh = $$lineHeights;
    final cached = _at(lh, lineIndex);
    if (jsTruthy(cached)) {
      return cached!;
    }

    // char 0 is measured before the line cycle because it needs to char
    // emptylines
    var maxHeight = getHeightOfChar(lineIndex, 0);
    for (var i = 1, len = $textLines[lineIndex].length; i < len; i++) {
      maxHeight = math.max(getHeightOfChar(lineIndex, i), maxHeight);
    }

    final value = maxHeight * $fontSizeMult;
    _put(lh, lineIndex, value);
    return value;
  }

  /// Calculate height of line at 'lineIndex'
  /// @param {Number} lineIndex index of line to calculate
  /// @return {Number}
  double getHeightOfLine(int lineIndex) {
    return getHeightOfLineImpl(lineIndex) * lineHeight;
  }

  /// Calculate text box height
  double calcTextHeight() {
    double height = 0;
    for (var i = 0, len = $textLines.length; i < len; i++) {
      height += i == len - 1 ? getHeightOfLineImpl(i) : getHeightOfLine(i);
    }
    return height;
  }

  /// @private
  /// @return {Number} Left offset
  double $getLeftOffset() {
    return direction == LTR ? -width / 2 : width / 2;
  }

  /// @private
  /// @return {Number} Top offset
  double $getTopOffset() {
    return -height / 2;
  }

  /// @private
  /// @param {CanvasRenderingContext2D} ctx Context to render on
  /// @param {String} method Method name ("fillText" or "strokeText")
  void $renderTextCommon(web.CanvasRenderingContext2D ctx, String method) {
    ctx.save();
    double lineHeights = 0;
    final left = $getLeftOffset(), top = $getTopOffset();
    for (var i = 0, len = $textLines.length; i < len; i++) {
      $renderTextLine(
        method,
        ctx,
        $textLines[i],
        left + $getLineLeftOffset(i),
        top + lineHeights + getHeightOfLineImpl(i),
        i,
      );
      lineHeights += getHeightOfLine(i);
    }
    ctx.restore();
  }

  /// @private
  /// @param {CanvasRenderingContext2D} ctx Context to render on
  void $renderTextFill(web.CanvasRenderingContext2D ctx) {
    if (!jsTruthy(fill) && !styleHas(FILL)) {
      return;
    }

    $renderTextCommon(ctx, 'fillText');
  }

  /// @private
  /// @param {CanvasRenderingContext2D} ctx Context to render on
  void $renderTextStroke(web.CanvasRenderingContext2D ctx) {
    if ((!jsTruthy(stroke) || strokeWidth == 0) && isEmptyStyles()) {
      return;
    }

    if (shadow != null && !shadow!.affectStroke) {
      $removeShadow(ctx);
    }

    ctx.save();
    $setLineDash(ctx, strokeDashArray);
    ctx.beginPath();
    $renderTextCommon(ctx, 'strokeText');
    ctx.closePath();
    ctx.restore();
  }

  /// @private
  /// @param {String} method fillText or strokeText.
  /// @param {CanvasRenderingContext2D} ctx Context to render on
  /// @param {Array} line Content of the line, split in an array by grapheme
  /// @param {Number} left
  /// @param {Number} top
  /// @param {Number} lineIndex
  void $renderChars(String method, web.CanvasRenderingContext2D ctx,
      List<String> line, double left, double top, int lineIndex) {
    final isJustify = textAlign.contains(JUSTIFY),
        path = this.path,
        shortCut = !isJustify &&
            charSpacing == 0 &&
            isEmptyStyles(lineIndex) &&
            path == null,
        isLtr = direction == LTR,
        sign = direction == LTR ? 1 : -1,
        // this was changed in the PR #7674
        // currentDirection = ctx.canvas.getAttribute('dir');
        currentDirection = ctx.direction;

    Map<String, dynamic>? actualStyle;
    Map<String, dynamic>? nextStyle;
    var charsToRender = '';
    GraphemeBBox charBox;
    double boxWidth = 0;
    bool timeToRender;
    double drawingLeft;

    ctx.save();
    if (currentDirection != direction) {
      ctx.canvas.setAttribute('dir', isLtr ? LTR : RTL);
      ctx.direction = isLtr ? LTR : RTL;
      ctx.textAlign = isLtr ? LEFT : RIGHT;
    }
    top -= getHeightOfLineImpl(lineIndex) * $fontSizeFraction;
    if (shortCut) {
      // render all the line in one pass without checking
      // drawingLeft = isLtr ? left : left - this.getLineWidth(lineIndex);
      $renderChar(method, ctx, lineIndex, 0, line.join(''), left, top);
      ctx.restore();
      return;
    }
    for (var i = 0, len = line.length - 1; i <= len; i++) {
      timeToRender = i == len || charSpacing != 0 || path != null;
      charsToRender += line[i];
      charBox = $$charBounds[lineIndex]![i];
      if (boxWidth == 0) {
        left += sign * (charBox.kernedWidth - charBox.width);
        boxWidth += charBox.width;
      } else {
        boxWidth += charBox.kernedWidth;
      }
      if (isJustify && !timeToRender) {
        if ($reSpaceAndTab.hasMatch(line[i])) {
          timeToRender = true;
        }
      }
      if (!timeToRender) {
        // if we have charSpacing, we render char by char
        actualStyle = actualStyle ?? getCompleteStyleDeclaration(lineIndex, i);
        nextStyle = getCompleteStyleDeclaration(lineIndex, i + 1);
        timeToRender = hasStyleChanged(actualStyle, nextStyle, false);
      }
      if (timeToRender) {
        if (path != null) {
          ctx.save();
          ctx.translate(charBox.renderLeft!, charBox.renderTop!);
          ctx.rotate(charBox.angle!);
          $renderChar(
            method,
            ctx,
            lineIndex,
            i,
            charsToRender,
            -boxWidth / 2,
            0,
          );
          ctx.restore();
        } else {
          drawingLeft = left;
          $renderChar(
            method,
            ctx,
            lineIndex,
            i,
            charsToRender,
            drawingLeft,
            top,
          );
        }
        charsToRender = '';
        actualStyle = nextStyle;
        left += sign * boxWidth;
        boxWidth = 0;
      }
    }
    ctx.restore();
  }

  /// This function try to patch the missing gradientTransform on canvas gradients.
  /// transforming a context to transform the gradient, is going to transform the stroke too.
  /// we want to transform the gradient but not the stroke operation, so we create
  /// a transformed gradient on a pattern and then we use the pattern instead of the gradient.
  /// this method has drawbacks: is slow, is in low resolution, needs a patch for when the size
  /// is limited.
  /// @private
  /// @param {TFiller} filler a fabric gradient instance
  /// @return {CanvasPattern} a pattern to use as fill/stroke style
  web.CanvasPattern $applyPatternGradientTransformText(TFiller filler) {
    // TODO: verify compatibility with strokeUniform
    final width = this.width + strokeWidth,
        height = this.height + strokeWidth,
        pCanvas = createCanvasElementFor(TSize(width: width, height: height)),
        pCtx = pCanvas.getContext('2d') as web.CanvasRenderingContext2D;
    pCanvas.width = width.toInt();
    pCanvas.height = height.toInt();
    pCtx.beginPath();
    pCtx.moveTo(0, 0);
    pCtx.lineTo(width, 0);
    pCtx.lineTo(width, height);
    pCtx.lineTo(0, height);
    pCtx.closePath();
    pCtx.translate(width / 2, height / 2);
    final live = _toLive(filler, pCtx);
    if (live != null) pCtx.fillStyle = live;
    $applyPatternGradientTransform(pCtx, filler);
    pCtx.fill();
    return pCtx.createPattern(pCanvas, 'no-repeat')!;
  }

  /// [property] is `'fillStyle'` or `'strokeStyle'` (TS: `` `${T}Style` ``).
  TPatternOffsets handleFiller(
      web.CanvasRenderingContext2D ctx, String property, Object? filler) {
    double offsetX, offsetY;
    void assignStyle(JSAny? jsValue) {
      if (jsValue == null) return;
      if (property == 'fillStyle') {
        ctx.fillStyle = jsValue;
      } else {
        ctx.strokeStyle = jsValue;
      }
    }

    // TS: isFiller(filler)
    if (filler is Gradient || filler is Pattern) {
      if ((filler is Gradient &&
              (filler.gradientUnits == 'percentage' ||
                  filler.gradientTransform != null)) ||
          (filler is Pattern && filler.patternTransform != null)) {
        // need to transform gradient in a pattern.
        // this is a slow process. If you are hitting this codepath, and the object
        // is not using caching, you should consider switching it on.
        // we need a canvas as big as the current object caching canvas.
        offsetX = -width / 2;
        offsetY = -height / 2;
        ctx.translate(offsetX, offsetY);
        assignStyle($applyPatternGradientTransformText(filler!));
        return (offsetX: offsetX, offsetY: offsetY);
      } else {
        // is a simple gradient or pattern
        assignStyle(_toLive(filler!, ctx));
        return $applyPatternGradientTransform(ctx, filler);
      }
    } else if (filler is String) {
      // is a color
      assignStyle(filler.toJS);
    }
    return (offsetX: 0, offsetY: 0);
  }

  static JSAny? _toLive(Object filler, web.CanvasRenderingContext2D ctx) {
    if (filler is Gradient) {
      return filler.toLive(ctx) as JSAny?;
    }
    if (filler is Pattern) {
      return filler.toLive(ctx) as JSAny?;
    }
    return null;
  }

  /// This function prepare the canvas for a stroke style, and stroke and strokeWidth
  /// need to be sent in as defined
  /// @param {CanvasRenderingContext2D} ctx
  /// @param {CompleteTextStyleDeclaration} style with stroke and strokeWidth defined
  /// @returns
  @override
  TPatternOffsets $setStrokeStyles(
      web.CanvasRenderingContext2D ctx, Map<String, dynamic> style) {
    ctx.lineWidth = toDouble(style['strokeWidth']);
    ctx.lineCap = strokeLineCap;
    ctx.lineDashOffset = strokeDashOffset;
    ctx.lineJoin = strokeLineJoin;
    ctx.miterLimit = strokeMiterLimit;
    return handleFiller(ctx, 'strokeStyle', style['stroke']);
  }

  /// This function prepare the canvas for a ill style, and fill
  /// need to be sent in as defined
  /// @param {CanvasRenderingContext2D} ctx
  /// @param {CompleteTextStyleDeclaration} style with ill defined
  /// @returns
  @override
  TPatternOffsets $setFillStyles(
      web.CanvasRenderingContext2D ctx, Map<String, dynamic> style) {
    return handleFiller(ctx, 'fillStyle', style['fill']);
  }

  /// @private
  /// @param {String} method
  /// @param {CanvasRenderingContext2D} ctx Context to render on
  /// @param {Number} lineIndex
  /// @param {Number} charIndex
  /// @param {String} _char
  /// @param {Number} left Left coordinate
  /// @param {Number} top Top coordinate
  /// @param {Number} lineHeight Height of the line
  void $renderChar(
    String method,
    web.CanvasRenderingContext2D ctx,
    int lineIndex,
    int charIndex,
    String char,
    double left,
    double top,
  ) {
    final decl = $getStyleDeclaration(lineIndex, charIndex),
        fullDecl = getCompleteStyleDeclaration(lineIndex, charIndex),
        shouldFill = method == 'fillText' && jsTruthy(fullDecl['fill']),
        shouldStroke = method == 'strokeText' &&
            jsTruthy(fullDecl['stroke']) &&
            jsTruthy(fullDecl['strokeWidth']);

    if (!shouldStroke && !shouldFill) {
      return;
    }
    ctx.save();

    ctx.font = $getFontDeclaration(fullDecl);

    if (jsTruthy(decl['textBackgroundColor'])) {
      $removeShadow(ctx);
    }
    if (jsTruthy(decl['deltaY'])) {
      top += toDouble(decl['deltaY']);
    }

    if (shouldFill) {
      final fillOffsets = $setFillStyles(ctx, fullDecl);
      ctx.fillText(
        char,
        left - fillOffsets.offsetX,
        top - fillOffsets.offsetY,
      );
    }

    if (shouldStroke) {
      final strokeOffsets = $setStrokeStyles(ctx, fullDecl);
      ctx.strokeText(
        char,
        left - strokeOffsets.offsetX,
        top - strokeOffsets.offsetY,
      );
    }

    ctx.restore();
  }

  /// Turns the character into a 'superior figure' (i.e. 'superscript')
  /// @param {Number} start selection start
  /// @param {Number} end selection end
  void setSuperscript(int start, int end) {
    $setScript(start, end, superscript);
  }

  /// Turns the character into an 'inferior figure' (i.e. 'subscript')
  /// @param {Number} start selection start
  /// @param {Number} end selection end
  void setSubscript(int start, int end) {
    $setScript(start, end, subscript);
  }

  /// Applies 'schema' at given position
  /// @private
  /// @param {Number} start selection start
  /// @param {Number} end selection end
  /// @param {Number} schema
  void $setScript(int start, int end, Map<String, double> schema) {
    final loc = get2DCursorLocation(start, true),
        fontSize = toDouble(
            getValueOfPropertyAt(loc.lineIndex, loc.charIndex, 'fontSize')),
        dy = toDouble(
            getValueOfPropertyAt(loc.lineIndex, loc.charIndex, 'deltaY')),
        style = <String, dynamic>{
          'fontSize': fontSize * schema['size']!,
          'deltaY': dy + fontSize * schema['baseline']!,
        };
    setSelectionStyles(style, start, end);
  }

  /// @private
  /// @param {Number} lineIndex index text line
  /// @return {Number} Line left offset
  double $getLineLeftOffset(int lineIndex) {
    final lineWidth = getLineWidth(lineIndex),
        lineDiff = width - lineWidth,
        textAlign = this.textAlign,
        direction = this.direction,
        isEndOfWrapping = this.isEndOfWrapping(lineIndex);
    double leftOffset = 0;
    if (textAlign == JUSTIFY ||
        (textAlign == JUSTIFY_CENTER && !isEndOfWrapping) ||
        (textAlign == JUSTIFY_RIGHT && !isEndOfWrapping) ||
        (textAlign == JUSTIFY_LEFT && !isEndOfWrapping)) {
      return 0;
    }
    if (textAlign == CENTER) {
      leftOffset = lineDiff / 2;
    }
    if (textAlign == RIGHT) {
      leftOffset = lineDiff;
    }
    if (textAlign == JUSTIFY_CENTER) {
      leftOffset = lineDiff / 2;
    }
    if (textAlign == JUSTIFY_RIGHT) {
      leftOffset = lineDiff;
    }
    if (direction == RTL) {
      if (textAlign == RIGHT || textAlign == JUSTIFY_RIGHT) {
        leftOffset = 0;
      } else if (textAlign == LEFT || textAlign == JUSTIFY_LEFT) {
        leftOffset = -lineDiff;
      } else if (textAlign == CENTER || textAlign == JUSTIFY_CENTER) {
        leftOffset = -lineDiff / 2;
      }
    }
    return leftOffset;
  }

  /// @private
  void $clearCache() {
    $forceClearCache = false;
    $$lineWidths = <double?>[];
    $$lineHeights = <double?>[];
    $$charBounds = <List<GraphemeBBox>?>[];
  }

  /// Measure a single line given its index. Used to calculate the initial
  /// text bounding box. The values are calculated and stored in __lineWidths cache.
  /// @private
  /// @param {Number} lineIndex line number
  /// @return {Number} Line width
  double getLineWidth(int lineIndex) {
    final cached = _at($$lineWidths, lineIndex);
    if (cached != null) {
      return cached;
    }

    final width = measureLine(lineIndex).width;
    _put($$lineWidths, lineIndex, width);
    return width;
  }

  double $getWidthOfCharSpacing() {
    if (charSpacing != 0) {
      return (fontSize * charSpacing) / 1000;
    }
    return 0;
  }

  /// Retrieves the value of property at given character position
  /// @param {Number} lineIndex the line number
  /// @param {Number} charIndex the character number
  /// @param {String} property the property name
  /// @returns the value of 'property'
  dynamic getValueOfPropertyAt(
      int lineIndex, int charIndex, StylePropertiesType property) {
    final charStyle = $getStyleDeclaration(lineIndex, charIndex);
    return charStyle[property] ?? getProperty(property);
  }

  /// @private
  /// @param {CanvasRenderingContext2D} ctx Context to render on
  void $renderTextDecoration(web.CanvasRenderingContext2D ctx, String type) {
    if (!jsTruthy(getProperty(type)) && !styleHas(type)) {
      return;
    }
    var topOffset = $getTopOffset();
    final leftOffset = $getLeftOffset(),
        path = this.path,
        charSpacing = $getWidthOfCharSpacing(),
        offsetAligner =
            type == 'linethrough' ? 0.5 : (type == 'overline' ? 1 : 0),
        offsetY = offsets[type]!;
    for (var i = 0, len = $textLines.length; i < len; i++) {
      final heightOfLine = getHeightOfLine(i);
      if (!jsTruthy(getProperty(type)) && !styleHas(type, i)) {
        topOffset += heightOfLine;
        continue;
      }
      final line = $textLines[i];
      final maxHeight = heightOfLine / lineHeight;
      final lineLeftOffset = $getLineLeftOffset(i);
      double boxStart = 0;
      double boxWidth = 0;
      var lastDecoration = getValueOfPropertyAt(i, 0, type);
      var lastFill = getValueOfPropertyAt(i, 0, FILL);
      var lastDecorationColor =
          _or(getValueOfPropertyAt(i, 0, TEXT_DECORATION_COLOR), lastFill);
      var lastTickness = getValueOfPropertyAt(i, 0, TEXT_DECORATION_THICKNESS);
      var currentDecoration = lastDecoration;
      dynamic currentFill;
      var currentDecorationColor = lastDecorationColor;
      var currentTickness = lastTickness;
      final top = topOffset + maxHeight * (1 - $fontSizeFraction);
      var size = getHeightOfChar(i, 0);
      var dy = toDouble(getValueOfPropertyAt(i, 0, 'deltaY'));
      for (var j = 0, jlen = line.length; j < jlen; j++) {
        final charBox = $$charBounds[i]![j];
        currentDecoration = getValueOfPropertyAt(i, j, type);
        currentFill = getValueOfPropertyAt(i, j, FILL);
        currentDecorationColor =
            _or(getValueOfPropertyAt(i, j, TEXT_DECORATION_COLOR), currentFill);
        currentTickness = getValueOfPropertyAt(i, j, TEXT_DECORATION_THICKNESS);
        final currentSize = getHeightOfChar(i, j);
        final currentDy = toDouble(getValueOfPropertyAt(i, j, 'deltaY'));
        if (path != null &&
            jsTruthy(currentDecoration) &&
            jsTruthy(currentFill)) {
          final finalTickness = (fontSize * toDouble(currentTickness)) / 1000;
          ctx.save();
          // bug? verify currentDecorationColor is a valid fill here.
          _setCtxFillStyle(ctx, currentDecorationColor);
          ctx.translate(charBox.renderLeft!, charBox.renderTop!);
          ctx.rotate(charBox.angle!);
          ctx.fillRect(
            -charBox.kernedWidth / 2,
            offsetY * currentSize + currentDy - offsetAligner * finalTickness,
            charBox.kernedWidth,
            finalTickness,
          );
          ctx.restore();
        } else if ((currentDecoration != lastDecoration ||
                currentFill != lastFill ||
                currentDecorationColor != lastDecorationColor ||
                currentSize != size ||
                currentTickness != lastTickness ||
                currentDy != dy) &&
            boxWidth > 0) {
          final finalTickness = (fontSize * toDouble(lastTickness)) / 1000;
          var drawStart = leftOffset + lineLeftOffset + boxStart;
          if (direction == RTL) {
            drawStart = width - drawStart - boxWidth;
          }
          if (jsTruthy(lastDecoration) &&
              jsTruthy(lastDecorationColor) &&
              jsTruthy(lastTickness)) {
            // bug? verify lastDecorationColor is a valid fill here.
            _setCtxFillStyle(ctx, lastDecorationColor);
            ctx.fillRect(
              drawStart,
              top + offsetY * size + dy - offsetAligner * finalTickness,
              boxWidth,
              finalTickness,
            );
          }
          boxStart = charBox.left;
          boxWidth = charBox.width;
          lastDecoration = currentDecoration;
          lastDecorationColor = currentDecorationColor;
          lastTickness = currentTickness;
          lastFill = currentFill;
          size = currentSize;
          dy = currentDy;
        } else {
          boxWidth += charBox.kernedWidth;
        }
      }
      var drawStart = leftOffset + lineLeftOffset + boxStart;
      if (direction == RTL) {
        drawStart = width - drawStart - boxWidth;
      }
      _setCtxFillStyle(ctx, currentDecorationColor);
      final finalTickness = (fontSize * toDouble(currentTickness)) / 1000;
      if (jsTruthy(currentDecoration) &&
          jsTruthy(currentDecorationColor) &&
          jsTruthy(currentTickness)) {
        ctx.fillRect(
          drawStart,
          top + offsetY * size + dy - offsetAligner * finalTickness,
          boxWidth - charSpacing,
          finalTickness,
        );
      }
      topOffset += heightOfLine;
    }
    // if there is text background color no
    // other shadows should be casted
    $removeShadow(ctx);
  }

  /// JS `a || b`.
  static dynamic _or(dynamic a, dynamic b) => jsTruthy(a) ? a : b;

  /// return font declaration string for canvas context
  /// @param {Object} [styleObject] object
  /// @returns {String} font declaration formatted for canvas context.
  String $getFontDeclaration(
      [Map<String, dynamic>? styleObject, bool forMeasuring = false]) {
    final style = styleObject ?? const <String, dynamic>{};
    final String fontFamily =
        (style['fontFamily'] ?? this.fontFamily).toString();
    final Object fontStyle = style['fontStyle'] ?? this.fontStyle;
    final Object fontWeight = style['fontWeight'] ?? this.fontWeight;
    final Object fontSize = style['fontSize'] ?? this.fontSize;
    final parsedFontFamily = fontFamily.contains("'") ||
            fontFamily.contains('"') ||
            fontFamily.contains(',') ||
            _isGenericFont(fontFamily.toLowerCase())
        ? fontFamily
        : '"$fontFamily"';
    // PORT NOTE (perf): TS `[...].join(' ')`; interpolation builds the same
    // string without the intermediate list.
    return '${_jsString(fontStyle)} ${_jsString(fontWeight)} '
        '${forMeasuring ? jsNumberToString(CACHE_FONT_SIZE) : _jsString(fontSize)}px '
        '$parsedFontFamily';
  }

  /// `FabricText.genericFonts.includes(family)` with typed string compares.
  static bool _isGenericFont(String family) {
    final fonts = FabricText.genericFonts;
    for (var i = 0; i < fonts.length; i++) {
      if (fonts[i] == family) return true;
    }
    return false;
  }

  /// Renders text instance on a specified context
  /// @param {CanvasRenderingContext2D} ctx Context to render on
  @override
  void render(web.CanvasRenderingContext2D ctx) {
    if (!visible) {
      return;
    }
    if (canvas != null &&
        canvas!.skipOffscreen &&
        group == null &&
        !isOnScreen()) {
      return;
    }
    if ($forceClearCache) {
      initDimensions();
    }
    super.render(ctx);
  }

  /// Override this method to customize grapheme splitting
  /// @todo the util `graphemeSplit` needs to be injectable in some way.
  /// is more comfortable to inject the correct util rather than having to override text
  /// in the middle of the prototype chain
  /// @param {string} value
  /// @returns {string[]} array of graphemes
  List<String> graphemeSplit(String value) {
    return lang_string.graphemeSplit(value);
  }

  /// Returns the text as an array of lines.
  /// @param {String} text text to split
  /// @returns  Lines in the text
  TextLinesInfo $splitTextIntoLines(String text) {
    final lines = text.split($reNewline),
        newLines = List<List<String>>.filled(lines.length, const <String>[]),
        newText = <String>[];
    // PORT NOTE (perf): TS rebuilds the array on every line
    // (`newText = [...newText, ...newLines[i], ...newLine]`); appending
    // gives the same list in linear time.
    for (var i = 0; i < lines.length; i++) {
      newLines[i] = graphemeSplit(lines[i]);
      newText
        ..addAll(newLines[i])
        ..add('\n');
    }
    newText.removeLast();
    return TextLinesInfo(
      $unwrappedLines: newLines,
      lines: lines,
      graphemeText: newText,
      graphemeLines: newLines,
    );
  }

  /// Returns object representation of an instance
  /// @param {Array} [propertiesToInclude] Any properties that you might want to additionally include in the output
  /// @return {Object} Object representation of an instance
  @override
  Map<String, dynamic> toObject(
      [List<String> propertiesToInclude = const <String>[]]) {
    // PORT NOTE (perf): the fresh map returned by super is extended in
    // place (same keys and order as the TS spread).
    final object = super.toObject([...additionalProps, ...propertiesToInclude]);
    object['styles'] = stylesToArray(styles, text);
    if (path != null) object['path'] = path!.toObject();
    return object;
  }

  @override
  FabricText set(Object key, [Object? value]) {
    final textLayoutProperties = constructorTextLayoutProperties;
    super.set(key, value);
    var needsDims = false;
    var isAddingPath = false;
    if (key is Map) {
      for (final k in key.keys) {
        final keyStr = '$k';
        if (keyStr == 'path') {
          setPathInfo();
        }
        needsDims = needsDims || _containsKey(textLayoutProperties, keyStr);
        isAddingPath = isAddingPath || keyStr == 'path';
      }
    } else {
      needsDims = key is String && _containsKey(textLayoutProperties, key);
      isAddingPath = key == 'path';
    }
    if (isAddingPath) {
      setPathInfo();
    }
    if (needsDims && initialized == true) {
      initDimensions();
      setCoords();
    }
    return this;
  }

  /// `list.contains(key)` with typed string compares (perf).
  static bool _containsKey(List<String> list, String key) {
    for (var i = 0; i < list.length; i++) {
      if (list[i] == key) return true;
    }
    return false;
  }

  /// Returns complexity of an instance
  /// @return {Number} complexity
  @override
  int complexity() {
    return 1;
  }

  /// List of generic font families
  /// @see https://developer.mozilla.org/en-US/docs/Web/CSS/font-family#generic-name
  static List<String> genericFonts = <String>[
    'serif',
    'sans-serif',
    'monospace',
    'cursive',
    'fantasy',
    'system-ui',
    'ui-serif',
    'ui-sans-serif',
    'ui-monospace',
    'ui-rounded',
    'math',
    'emoji',
    'fangsong',
  ];

  /* _FROM_SVG_START_ */

  /// List of attribute names to account for when parsing SVG element (used by {@link FabricText.fromElement})
  /// @see: http://www.w3.org/TR/SVG/text.html#TextElement
  static List<String> ATTRIBUTE_NAMES = <String>[
    ...SHARED_ATTRIBUTES,
    'x',
    'y',
    'dx',
    'dy',
    'font-family',
    'font-style',
    'font-weight',
    'font-size',
    'letter-spacing',
    'text-decoration',
    'text-decoration-thickness',
    'text-decoration-color',
    'text-anchor',
  ];

  /// Returns FabricText instance from an SVG element (<b>not yet implemented</b>)
  /// @param {HTMLElement} element Element to parse
  /// @param {Object} [options] Options object
  static Future<FabricText> fromElement(
    web.Element element, [
    Map<String, dynamic>? options,
    Map<String, dynamic>? cssRules,
  ]) async {
    final parsedAttributes = parseAttributes(
        element, FabricText.ATTRIBUTE_NAMES, _cssRules(cssRules));

    final restOfOptions = <String, dynamic>{...?options, ...parsedAttributes};
    final textAnchor = restOfOptions.remove('textAnchor') ?? LEFT;
    final textDecoration =
        (restOfOptions.remove('textDecoration') ?? '') as Object;
    final dx = toDouble(restOfOptions.remove('dx') ?? 0);
    final dy = toDouble(restOfOptions.remove('dy') ?? 0);
    final top = toDouble(restOfOptions.remove('top') ?? 0);
    final left = toDouble(restOfOptions.remove('left') ?? 0);
    final fontSize = restOfOptions.remove('fontSize') ?? DEFAULT_SVG_FONT_SIZE;
    final strokeWidth = restOfOptions.remove('strokeWidth') ?? 1;

    final textContent = normalizeWs(element.textContent ?? '').trim();

    // this code here is probably the usual issue for SVG center find
    // this can later looked at again and probably removed.

    final textDecorationStr = '$textDecoration';
    final text = FabricText(textContent, <String, dynamic>{
      'left': left + dx,
      'top': top + dy,
      'underline': textDecorationStr.contains('underline'),
      'overline': textDecorationStr.contains('overline'),
      'linethrough': textDecorationStr.contains('line-through'),
      // we initialize this as 0
      'strokeWidth': 0,
      'fontSize': fontSize,
      ...restOfOptions,
    });
    final textHeightScaleFactor = text.getScaledHeight() / text.height,
        lineHeightDiff =
            (text.height + text.strokeWidth) * text.lineHeight - text.height,
        scaledDiff = lineHeightDiff * textHeightScaleFactor,
        textHeight = text.getScaledHeight() + scaledDiff;

    double offX = 0;
    /*
      Adjust positioning:
        x/y attributes in SVG correspond to the bottom-left corner of text bounding box
        fabric output by default at top, left.
    */
    if (textAnchor == CENTER) {
      offX = text.getScaledWidth() / 2;
    }
    if (textAnchor == RIGHT) {
      offX = text.getScaledWidth();
    }
    text.set(<String, dynamic>{
      'left': text.left - offX,
      'top': text.top -
          (textHeight - text.fontSize * (0.07 + text.$fontSizeFraction)) /
              text.lineHeight,
      'strokeWidth': strokeWidth,
    });
    return text;
  }

  /* _FROM_SVG_END_ */

  /// Returns FabricText instance from an object representation
  /// @param {Object} object plain js Object to create an instance from
  /// @returns {Promise<FabricText>}
  static Future<FabricText> fromObject(Map<String, dynamic> object,
      [Map<String, dynamic>? options]) {
    return BaseFabricObject.$fromObject<FabricText>(
      FabricText.prepareStylesForFromObject(object),
      options: options,
      extraParam: 'text',
      createWithExtra: (text, opts) => FabricText('${text ?? ''}', opts),
    );
  }

  /// Dart-only helper shared by the `fromObject` of FabricText/IText/Textbox:
  /// TS `{ ...object, styles: stylesFromArray(object.styles || {}, object.text) }`.
  static Map<String, dynamic> prepareStylesForFromObject(
      Map<String, dynamic> object) {
    final Object? rawStyles = object['styles'];
    return <String, dynamic>{
      ...object,
      'styles': stylesFromArray(
        rawStyles is List ? rawStyles : toTextStyle(rawStyles),
        '${object['text'] ?? ''}',
      ),
    };
  }
}

CSSRules? _cssRules(Map<String, dynamic>? rules) {
  if (rules == null || rules is CSSRules) return rules as CSSRules?;
  return rules.map((k, v) => MapEntry(k, Map<String, String>.from(v as Map)));
}
