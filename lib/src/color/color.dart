// Port of fabric.js `src/color/Color.ts`.

import '../util/internals/js_compat.dart';
import '../util/internals/normalize_white_space.dart';
import '../util/misc/radians_degrees_conversion.dart';
import 'color_map.dart';
import 'constants.dart';
import 'typedefs.dart';
import 'util.dart';

/// @class Color common color operations
/// @see http://fabric5.fabricjs.com/fabric-intro-part-2#colors colors
class Color {
  /// @param {string} [color] optional in hex or rgb(a) or hsl format or from known color list
  ///
  /// [color] can be a `String`, a `List<num>` (`[r, g, b]` or `[r, g, b, a]`),
  /// another [Color] or `null`.
  Color([TColorArg? color]) {
    if (color == null || (color is String && color.isEmpty)) {
      // we default to black as canvas does
      setSource([0, 0, 0, 1]);
    } else if (color is Color) {
      setSource([...color.$source]);
    } else if (color is List) {
      final r = (color[0] as num).toDouble(),
          g = (color[1] as num).toDouble(),
          b = (color[2] as num).toDouble(),
          a = color.length > 3 && color[3] != null
              ? (color[3] as num).toDouble()
              : 1.0;
      setSource([r, g, b, a]);
    } else {
      setSource($tryParsingColor(color.toString()));
    }
  }

  /// TS: `private _source`
  late TRGBAColorSource $source;

  bool isUnrecognised = false;

  /// @private
  /// @param {string} [color] Color value to parse
  /// @returns {TRGBAColorSource}
  TRGBAColorSource $tryParsingColor(String color) {
    color = color.toLowerCase();
    if (ColorNameMap.containsKey(color)) {
      color = ColorNameMap[color]!;
    }
    if (color == 'transparent') {
      return [255, 255, 255, 0];
    }
    final source = Color.sourceFromHex(color) ??
        Color.sourceFromRgb(color) ??
        Color.sourceFromHsl(color);
    if (source != null) {
      return source;
    }
    // color is not recognized
    // we default to black as canvas does
    isUnrecognised = true;
    return [0, 0, 0, 1];
  }

  /// Returns source of this color (where source is an array representation; ex: [200, 200, 100, 1])
  /// @return {TRGBAColorSource}
  TRGBAColorSource getSource() => $source;

  /// Sets source of this color (where source is an array representation; ex: [200, 200, 100, 1])
  /// @param {TRGBAColorSource} source
  void setSource(TRGBAColorSource source) {
    $source = source;
  }

  /// Returns color representation in RGB format
  /// @return {String} ex: rgb(0-255,0-255,0-255)
  String toRgb() {
    final s = getSource();
    return 'rgb(${jsNumToString(s[0])},${jsNumToString(s[1])},${jsNumToString(s[2])})';
  }

  /// Returns color representation in RGBA format
  /// @return {String} ex: rgba(0-255,0-255,0-255,0-1)
  String toRgba() => 'rgba(${getSource().map(jsNumToString).join(',')})';

  /// Returns color representation in HSL format
  /// @return {String} ex: hsl(0-360,0%-100%,0%-100%)
  String toHsl() {
    final s = getSource();
    final hsl = rgb2Hsl(s[0], s[1], s[2], s[3]);
    return 'hsl(${jsNumToString(hsl[0])},${jsNumToString(hsl[1])}%,${jsNumToString(hsl[2])}%)';
  }

  /// Returns color representation in HSLA format
  /// @return {String} ex: hsla(0-360,0%-100%,0%-100%,0-1)
  String toHsla() {
    final s = getSource();
    final hsl = rgb2Hsl(s[0], s[1], s[2], s[3]);
    return 'hsla(${jsNumToString(hsl[0])},${jsNumToString(hsl[1])}%,${jsNumToString(hsl[2])}%,${jsNumToString(hsl[3])})';
  }

  /// Returns color representation in HEX format
  /// @return {String} ex: FF5555
  String toHex() {
    final fullHex = toHexa();
    return fullHex.substring(0, 6);
  }

  /// Returns color representation in HEXA format
  /// @return {String} ex: FF5555CC
  String toHexa() {
    final s = getSource();
    return '${hexify(s[0])}${hexify(s[1])}${hexify(s[2])}${hexify(jsRound(s[3] * 255))}';
  }

  /// Gets value of alpha channel for this color
  /// @return {Number} 0-1
  double getAlpha() => getSource()[3];

  /// Sets value of alpha channel for this color
  /// @param {Number} alpha Alpha value 0-1
  /// @return {Color} thisArg
  Color setAlpha(num alpha) {
    $source[3] = alpha.toDouble();
    return this;
  }

  /// Transforms color to its grayscale representation
  /// @return {Color} thisArg
  Color toGrayscale() {
    setSource(greyAverage(getSource()));
    return this;
  }

  /// Transforms color to its black and white representation
  /// @param {Number} threshold
  /// @return {Color} thisArg
  Color toBlackWhite([num? threshold]) {
    final grey = greyAverage(getSource());
    final average = grey[0], a = grey[3];
    final t = (threshold == null || threshold == 0 || threshold.isNaN)
        ? 127
        : threshold;
    final double bOrW = average < t ? 0 : 255;
    setSource([bOrW, bOrW, bOrW, a]);
    return this;
  }

  /// Overlays color with another color
  /// @param {String|Color} otherColor
  /// @return {Color} thisArg
  Color overlayWith(Object otherColor) {
    final Color other = otherColor is Color ? otherColor : Color(otherColor);

    final source = getSource();
    const otherAlpha = 0.5;
    final otherSource = other.getSource();
    final rgb = [
      for (var index = 0; index < 3; index++)
        jsRound(
            source[index] * (1 - otherAlpha) + otherSource[index] * otherAlpha),
    ];

    setSource([rgb[0], rgb[1], rgb[2], source[3]]);
    return this;
  }

  /// Returns new color object, when given a color in RGB format
  /// @param {String} color Color value ex: rgb(0-255,0-255,0-255)
  /// @return {Color}
  static Color fromRgb(String color) => Color.fromRgba(color);

  /// Returns new color object, when given a color in RGBA format
  /// @param {String} color
  /// @return {Color}
  static Color fromRgba(String color) => Color(Color.sourceFromRgb(color));

  /// Returns array representation (ex: [100, 100, 200, 1]) of a color that's in RGB or RGBA format
  /// @param {String} color Color value ex: rgb(0-255,0-255,0-255), rgb(0%-100%,0%-100%,0%-100%)
  /// @return {TRGBAColorSource | undefined} source
  static TRGBAColorSource? sourceFromRgb(String color) {
    final match = reRGBa().firstMatch(normalizeWs(color));
    if (match != null) {
      final rgb = [1, 2, 3].map((i) {
        final value = match.group(i) ?? '';
        final parsedValue = parseFloat(value);
        return value.endsWith('%') ? jsRound(parsedValue * 2.55) : parsedValue;
      }).toList();
      return [rgb[0], rgb[1], rgb[2], fromAlphaToFloat(match.group(4))];
    }
    return null;
  }

  /// Returns new color object, when given a color in HSL format
  /// @param {String} color Color value ex: hsl(0-260,0%-100%,0%-100%)
  /// @return {Color}
  static Color fromHsl(String color) => Color.fromHsla(color);

  /// Returns new color object, when given a color in HSLA format
  /// @param {String} color
  /// @return {Color}
  static Color fromHsla(String color) => Color(Color.sourceFromHsl(color));

  /// Returns array representation (ex: [100, 100, 200, 1]) of a color that's in HSL or HSLA format.
  /// Adapted from <a href="https://rawgithub.com/mjijackson/mjijackson.github.com/master/2008/02/rgb-to-hsl-and-rgb-to-hsv-color-model-conversion-algorithms-in-javascript.html">https://github.com/mjijackson</a>
  /// @param {String} color Color value ex: hsl(0-360,0%-100%,0%-100%) or hsla(0-360,0%-100%,0%-100%, 0-1)
  /// @return {TRGBAColorSource | undefined} source
  /// @see http://http://www.w3.org/TR/css3-color/#hsl-color
  static TRGBAColorSource? sourceFromHsl(String color) {
    final match = reHSLa().firstMatch(normalizeWs(color));
    if (match == null) {
      return null;
    }
    final match1degrees = Color.parseAngletoDegrees(match.group(1) ?? '');

    final h = jsMod(jsMod(match1degrees, 360) + 360, 360) / 360,
        s = parseFloat(match.group(2)) / 100,
        l = parseFloat(match.group(3)) / 100;
    double r, g, b;

    if (s == 0) {
      r = g = b = l;
    } else {
      final q = l <= 0.5 ? l * (s + 1) : l + s - l * s, p = l * 2 - q;

      r = hue2rgb(p, q, h + 1 / 3);
      g = hue2rgb(p, q, h);
      b = hue2rgb(p, q, h - 1 / 3);
    }

    return [
      jsRound(r * 255),
      jsRound(g * 255),
      jsRound(b * 255),
      fromAlphaToFloat(match.group(4)),
    ];
  }

  /// Returns new color object, when given a color in HEX format
  /// @param {String} color Color value ex: FF5555
  /// @return {Color}
  static Color fromHex(String color) => Color(Color.sourceFromHex(color));

  /// Returns array representation (ex: [100, 100, 200, 1]) of a color that's in HEX format
  /// @param {String} color ex: FF5555 or FF5544CC (RGBa)
  /// @return {TRGBAColorSource | undefined} source
  static TRGBAColorSource? sourceFromHex(String color) {
    if (reHex().hasMatch(color)) {
      final value = color.substring(color.indexOf('#') + 1),
          isShortNotation = value.length <= 4;
      List<String> expandedValue;
      if (isShortNotation) {
        expandedValue = value.split('').map((hex) => hex + hex).toList();
      } else {
        expandedValue = [
          for (var i = 0; i + 2 <= value.length; i += 2)
            value.substring(i, i + 2),
        ];
      }
      final parsed = expandedValue
          .map((hexCouple) => int.parse(hexCouple, radix: 16).toDouble())
          .toList();
      final a = parsed.length > 3 ? parsed[3] : 255.0;
      return [parsed[0], parsed[1], parsed[2], a / 255];
    }
    return null;
  }

  /// Converts a string that could be any angle notation (50deg, 0.5turn, 2rad)
  /// into degrees without the 'deg' suffix
  /// @param {String} value ex: 0deg, 0.5turn, 2rad
  /// @return {Number} number in degrees or NaN if inputs are invalid
  static double parseAngletoDegrees(String value) {
    final lowercase = value.toLowerCase();
    final numeric = parseFloat(lowercase);

    if (lowercase.contains('rad')) {
      return radiansToDegrees(numeric);
    }

    if (lowercase.contains('turn')) {
      return numeric * 360;
    }

    // Value is probably just a number already in degrees eg '50'
    return numeric;
  }
}
