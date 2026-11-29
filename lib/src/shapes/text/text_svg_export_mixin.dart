// Port of fabric.js `src/shapes/Text/TextSVGExportMixin.ts`.
//
// TS: `class TextSVGExportMixin extends FabricObjectSVGExportMixin` applied with
// `applyMixins(FabricText, [TextSVGExportMixin])`. In Dart it is a mixin on
// `FabricObject`; every method runs with `this` being a `FabricText`
// (TS: `this: TextSVGExportMixin & FabricText`), hence the [_self] cast.

import '../../common_methods.dart';
import '../../config.dart';
import '../../constants.dart';
import '../../point.dart';
import '../../typedefs.dart';
import '../../util/internals/js_compat.dart';
import '../../util/internals/svg_export_check.dart';
import '../../util/lang_string.dart';
import '../../util/misc/matrix.dart';
import '../../util/misc/radians_degrees_conversion.dart';
import '../../util/misc/svg_export.dart';
import '../../util/misc/svg_parsing.dart';
import '../../util/misc/text_styles.dart';
import '../../util/misc/to_fixed.dart';
import '../object/fabric_object.dart';
import 'constants.dart';
import 'styled_text.dart';
import 'text.dart';

/// Missing style keys are `undefined` in TS (`Number(undefined)` is NaN, so
/// `getSafeSvgStyleNumber` returns the fallback), while Dart sees `null`
/// (which `Number(null)` would turn into `0`).
String _safeSvgStyleNumber(Object? value) =>
    value == null ? '' : getSafeSvgStyleNumber(value);

final RegExp _multipleSpacesRegex = RegExp(r'  +');
final RegExp _dblQuoteRegex = RegExp(r'"');

/// JS template-literal formatting of a value.
String _str(Object? value) =>
    value is num ? jsNumberToString(value) : '${value ?? ''}';

String _createSVGInlineRect(
  String color,
  double left,
  double top,
  double width,
  double height,
) {
  return '\t\t${createSVGRect(color, TBBox(left: left, top: top, width: width, height: height))}\n';
}

/// TS: `{ textSpans: string[]; textBgRects: string[] }`
class _SVGTextAndBg {
  _SVGTextAndBg({required this.textSpans, required this.textBgRects});

  final List<String> textSpans;
  final List<String> textBgRects;
}

/// TS: `{ textLeft, textTop, lineTop }`
class _SVGLeftTopOffsets {
  _SVGLeftTopOffsets({
    required this.textLeft,
    required this.textTop,
    required this.lineTop,
  });

  final double textLeft;
  final double textTop;
  final double lineTop;
}

mixin TextSVGExportMixin on FabricObject {
  FabricText get _self => this as FabricText;

  @override
  List<String> $toSVG([TSVGReviver? reviver]) {
    final offsets = _getSVGLeftTopOffsets(),
        textAndBg = _getSVGTextAndBg(offsets.textTop, offsets.textLeft);
    return _wrapSVGTextAndBg(textAndBg);
  }

  @override
  String toSVG([TSVGReviver? reviver]) {
    final textSvg = $createBaseSVGMarkup(
          $toSVG(),
          reviver: reviver,
          noStyle: true,
          withShadow: true,
        ),
        path = _self.path;
    if (path != null) {
      return textSvg +
          path.$createBaseSVGMarkup(
            path.$toSVG(),
            reviver: reviver,
            withShadow: true,
            additionalTransform: matrixToSVG(calcOwnMatrix()),
          );
    }
    return textSvg;
  }

  _SVGLeftTopOffsets _getSVGLeftTopOffsets() {
    return _SVGLeftTopOffsets(
      textLeft: -width / 2,
      textTop: -height / 2,
      lineTop: _self.getHeightOfLine(0),
    );
  }

  List<String> _wrapSVGTextAndBg(_SVGTextAndBg textAndBg) {
    final self = _self;
    const noShadow = true;
    final textDecoration = getSvgTextDecoration(<String, dynamic>{
      'overline': self.overline,
      'underline': self.underline,
      'linethrough': self.linethrough,
    });
    return [
      textAndBg.textBgRects.join(''),
      '\t\t<text xml:space="preserve" ',
      'font-family="${escapeXml(self.fontFamily.replaceAll(_dblQuoteRegex, "'"))}" ',
      'font-size="${escapeXml(_str(self.fontSize))}" ',
      self.fontStyle.isNotEmpty
          ? 'font-style="${escapeXml(self.fontStyle)}" '
          : '',
      jsTruthy(self.fontWeight)
          ? 'font-weight="${escapeXml(_str(self.fontWeight))}" '
          : '',
      textDecoration.isNotEmpty ? 'text-decoration="$textDecoration" ' : '',
      self.direction == 'rtl' ? 'direction="rtl" ' : '',
      'style="',
      getSvgStyles(noShadow),
      '"',
      addPaintOrder(),
      ' >',
      textAndBg.textSpans.join(''),
      '</text>\n',
    ];
  }

  /// @private
  /// @param {Number} textTopOffset Text top offset
  /// @param {Number} textLeftOffset Text left offset
  /// @return {Object}
  _SVGTextAndBg _getSVGTextAndBg(double textTopOffset, double textLeftOffset) {
    final self = _self;
    final textSpans = <String>[], textBgRects = <String>[];
    var height = textTopOffset;
    double lineOffset;

    // bounding-box background
    if (jsTruthy(backgroundColor)) {
      textBgRects.add(
        _createSVGInlineRect(
          backgroundColor,
          -width / 2,
          -this.height / 2,
          width,
          this.height,
        ),
      );
    }

    // text and text-background
    for (var i = 0, len = self.$textLines.length; i < len; i++) {
      lineOffset = self.$getLineLeftOffset(i);
      if (self.direction == 'rtl') {
        lineOffset += width;
      }
      if (jsTruthy(self.textBackgroundColor) ||
          self.styleHas('textBackgroundColor', i)) {
        _setSVGTextLineBg(
          textBgRects,
          i,
          textLeftOffset + lineOffset,
          height,
        );
      }
      _setSVGTextLineText(
        textSpans,
        i,
        textLeftOffset + lineOffset,
        height,
      );
      height += self.getHeightOfLine(i);
    }

    return _SVGTextAndBg(textSpans: textSpans, textBgRects: textBgRects);
  }

  String _createTextCharSpan(
    String char,
    TextStyleDeclaration styleDecl,
    double left,
    double top,
    GraphemeBBox charBox,
  ) {
    final numFractionDigit = config.NUM_FRACTION_DIGITS;
    final styleProps = getSvgSpanStyles(
          styleDecl,
          char != char.trim() || _multipleSpacesRegex.hasMatch(char),
        ),
        fillStyles = styleProps.isNotEmpty ? 'style="$styleProps" ' : '',
        dy = styleDecl['deltaY'],
        dySpan = jsTruthy(dy)
            ? ' dy="${toFixedString(dy as num, numFractionDigit)}" '
            : '',
        angle = charBox.angle,
        renderLeft = charBox.renderLeft,
        renderTop = charBox.renderTop,
        width = charBox.width;
    var angleAttr = '';
    if (renderLeft != null) {
      final wBy2 = width / 2;
      if (jsTruthy(angle)) {
        angleAttr =
            ' rotate="${toFixedString(radiansToDegrees(angle!), numFractionDigit)}" ';
      }
      final m = createRotateMatrix(
          TComposeMatrixArgs(angle: radiansToDegrees(angle ?? 0)));
      m[4] = renderLeft;
      m[5] = renderTop!;
      final renderPoint = Point(-wBy2, 0).transform(m);
      left = renderPoint.x;
      top = renderPoint.y;
    }

    return '<tspan x="${toFixedString(left, numFractionDigit)}" y="${toFixedString(top, numFractionDigit)}" $dySpan$angleAttr$fillStyles>${escapeXml(char)}</tspan>';
  }

  void _setSVGTextLineText(
    List<String> textSpans,
    int lineIndex,
    double textLeftOffset,
    double textTopOffset,
  ) {
    final self = _self;
    final lineHeight = self.getHeightOfLine(lineIndex),
        isJustify = self.textAlign.contains(JUSTIFY),
        line = self.$textLines[lineIndex];
    Map<String, dynamic>? actualStyle;
    Map<String, dynamic>? nextStyle;
    var charsToRender = '';
    GraphemeBBox charBox;
    TextStyleDeclaration style;
    double boxWidth = 0;
    bool timeToRender;

    textTopOffset +=
        (lineHeight * (1 - self.$fontSizeFraction)) / self.lineHeight;
    for (var i = 0, len = line.length - 1; i <= len; i++) {
      timeToRender = i == len || self.charSpacing != 0 || self.path != null;
      charsToRender += line[i];
      charBox = self.$$charBounds[lineIndex]![i];
      if (boxWidth == 0) {
        textLeftOffset += charBox.kernedWidth - charBox.width;
        boxWidth += charBox.width;
      } else {
        boxWidth += charBox.kernedWidth;
      }
      if (isJustify && !timeToRender) {
        if (self.$reSpaceAndTab.hasMatch(line[i])) {
          timeToRender = true;
        }
      }
      if (!timeToRender) {
        // if we have charSpacing or a path, we render char by char
        actualStyle =
            actualStyle ?? self.getCompleteStyleDeclaration(lineIndex, i);
        nextStyle = self.getCompleteStyleDeclaration(lineIndex, i + 1);
        timeToRender = hasStyleChanged(actualStyle, nextStyle, true);
      }
      if (timeToRender) {
        style = self.$getStyleDeclaration(lineIndex, i);
        textSpans.add(
          _createTextCharSpan(
            charsToRender,
            style,
            textLeftOffset,
            textTopOffset,
            charBox,
          ),
        );
        charsToRender = '';
        actualStyle = nextStyle;
        if (self.direction == 'rtl') {
          textLeftOffset -= boxWidth;
        } else {
          textLeftOffset += boxWidth;
        }
        boxWidth = 0;
      }
    }
  }

  void _setSVGTextLineBg(
    List<String> textBgRects,
    int i,
    double leftOffset,
    double textTopOffset,
  ) {
    final self = _self;
    final line = self.$textLines[i],
        heightOfLine = self.getHeightOfLine(i) / self.lineHeight;
    double boxWidth = 0, boxStart = 0;
    Object? currentColor;
    Object? lastColor = self.getValueOfPropertyAt(i, 0, 'textBackgroundColor');
    for (var j = 0; j < line.length; j++) {
      final bound = self.$$charBounds[i]![j];
      currentColor = self.getValueOfPropertyAt(i, j, 'textBackgroundColor');
      if (currentColor == lastColor) {
        boxWidth += bound.kernedWidth;
      } else {
        if (jsTruthy(lastColor)) {
          textBgRects.add(
            _createSVGInlineRect(
              '$lastColor',
              leftOffset + boxStart,
              textTopOffset,
              boxWidth,
              heightOfLine,
            ),
          );
        }
        boxStart = bound.left;
        boxWidth = bound.width;
        lastColor = currentColor;
      }
    }
    if (jsTruthy(currentColor)) {
      textBgRects.add(
        _createSVGInlineRect(
          '$lastColor',
          leftOffset + boxStart,
          textTopOffset,
          // the line width doesn't include the char spacing after the last char
          boxWidth - self.$getWidthOfCharSpacing(),
          heightOfLine,
        ),
      );
    }
  }

  /// Returns styles-string for svg-export
  /// @param {Boolean} skipShadow a boolean to skip shadow filter output
  /// @return {String}
  @override
  String getSvgStyles([bool skipShadow = false]) {
    final self = _self;
    final objectLevelTextDecorationColor =
        isSafeSvgStyleValue(self.textDecorationColor)
            ? ' text-decoration-color: ${escapeXml(self.textDecorationColor!)};'
            : '';
    return '${super.getSvgStyles(skipShadow)} text-decoration-thickness: ${toFixedString((self.textDecorationThickness * getObjectScaling().y) / 10, config.NUM_FRACTION_DIGITS)}%;$objectLevelTextDecorationColor white-space: pre;';
  }

  /// Returns styles-string for svg-export
  /// @param {Object} style the object from which to retrieve style properties
  /// @param {Boolean} useWhiteSpace a boolean to include an additional attribute in the style.
  /// @return {String}
  String getSvgSpanStyles(TextStyleDeclaration style, [bool? useWhiteSpace]) {
    final self = _self;
    final fontFamily = style['fontFamily'],
        strokeWidth = style['strokeWidth'],
        stroke = style['stroke'],
        fill = style['fill'],
        fontSize = style['fontSize'],
        fontStyle = style['fontStyle'],
        fontWeight = style['fontWeight'],
        textDecorationThickness = style['textDecorationThickness'],
        textDecorationColor = style['textDecorationColor'],
        linethrough = style['linethrough'],
        overline = style['overline'],
        underline = style['underline'];

    final textDecoration = getSvgTextDecoration(<String, dynamic>{
      'underline': underline ?? self.underline,
      'overline': overline ?? self.overline,
      'linethrough': linethrough ?? self.linethrough,
    });
    final thickness = jsTruthy(textDecorationThickness)
        ? textDecorationThickness
        : self.textDecorationThickness;
    final decorationColor = jsTruthy(textDecorationColor)
        ? textDecorationColor
        : self.textDecorationColor;
    final safeStrokeWidth = _safeSvgStyleNumber(strokeWidth);
    final safeFontFamily = getSafeSvgStyleToken(fontFamily);
    final safeFontSize = _safeSvgStyleNumber(fontSize);
    final safeFontStyle = getSafeSvgStyleToken(fontStyle);
    final Object? safeFontWeightNumber = _safeSvgStyleNumber(fontWeight);
    final Object? safeFontWeight = jsTruthy(safeFontWeightNumber)
        ? safeFontWeightNumber
        : getSafeSvgStyleToken(fontWeight);
    final safeDecorationColor = getSafeSvgStyleToken(decorationColor);
    return [
      jsTruthy(stroke) ? colorPropToSVG(STROKE, stroke) : '',
      jsTruthy(safeStrokeWidth)
          ? 'stroke-width: ${escapeXml(_str(safeStrokeWidth))}; '
          : '',
      jsTruthy(safeFontFamily)
          ? 'font-family: ${!'$safeFontFamily'.contains("'") && !'$safeFontFamily'.contains('"') ? "'${escapeXml('$safeFontFamily')}'" : escapeXml('$safeFontFamily')}; '
          : '',
      jsTruthy(safeFontSize)
          ? 'font-size: ${escapeXml(_str(safeFontSize))}px; '
          : '',
      jsTruthy(safeFontStyle)
          ? 'font-style: ${escapeXml(_str(safeFontStyle))}; '
          : '',
      jsTruthy(safeFontWeight)
          ? 'font-weight: ${escapeXml(_str(safeFontWeight))}; '
          : '',
      textDecoration.isNotEmpty
          ? 'text-decoration: $textDecoration; text-decoration-thickness: ${toFixedString((toDouble(thickness) * getObjectScaling().y) / 10, config.NUM_FRACTION_DIGITS)}%;${jsTruthy(safeDecorationColor) ? ' text-decoration-color: ${escapeXml(_str(safeDecorationColor))};' : ''} '
          : '',
      jsTruthy(fill) ? colorPropToSVG(FILL, fill) : '',
      useWhiteSpace == true ? 'white-space: pre; ' : '',
    ].join('');
  }

  /// Returns text-decoration property for svg-export
  /// @param {Object} style the object from which to retrieve style properties
  /// @return {String}
  String getSvgTextDecoration(TextStyleDeclaration style) {
    return ['overline', 'underline', 'line-through']
        .where((decoration) => jsTruthy(style[decoration.replaceAll('-', '')]))
        .join(' ');
  }
}
