// Port of fabric.js `src/Shadow.ts`.

import 'color/color.dart';
import 'common_methods.dart';
import 'config.dart';
import 'parser/constants.dart' show reNum;
import 'parser/js_compat.dart';
import 'point.dart';
import 'shapes/object/fabric_object.dart';
import 'util/internals/uid.dart';
import 'util/lang_string.dart';
import 'util/misc/pick.dart';
import 'util/misc/radians_degrees_conversion.dart';
import 'util/misc/to_fixed.dart';
import 'util/misc/vectors.dart';

///  Regex matching shadow offsetX, offsetY and blur (ex: "2px 2px 10px rgba(0,0,0,0.2)", "rgb(0,255,0) 2px 2px")
///  - (?:\s|^): This part captures either a whitespace character (\s) or the beginning of a line (^). It's non-capturing (due to (?:...)), meaning it doesn't create a capturing group.
///  - (-?\d+(?:\.\d*)?(?:px)?(?:\s?|$))?: This captures the first component of the shadow, which is the horizontal offset. Breaking it down:
///    - (-?\d+): Captures an optional minus sign followed by one or more digits (integer part of the number).
///    - (?:\.\d*)?: Optionally captures a decimal point followed by zero or more digits (decimal part of the number).
///    - (?:px)?: Optionally captures the "px" unit.
///    - (?:\s?|$): Captures either an optional whitespace or the end of the line. This whole part is wrapped in a non-capturing group and marked as optional with ?.
///  - (-?\d+(?:\.\d*)?(?:px)?(?:\s?|$))?: Similar to the previous step, this captures the vertical offset.
///
/// (\d+(?:\.\d*)?(?:px)?)?: This captures the blur radius. It's similar to the horizontal offset but without the optional minus sign.
///
/// (?:\s+(-?\d+(?:\.\d*)?(?:px)?(?:\s?|$))?){0,1}: This captures an optional part for the color. It allows for whitespace followed by a component with an optional minus sign, digits, decimal point, and "px" unit.
///
/// (?:$|\s): This captures either the end of the line or a whitespace character. It ensures that the match ends either at the end of the string or with a whitespace character.
const String _shadowOffsetRegex = r'(-?\d+(?:\.\d*)?(?:px)?(?:\s?|$))?';

final RegExp _reOffsetsAndBlur = RegExp(
  r'(?:\s|^)' +
      _shadowOffsetRegex +
      _shadowOffsetRegex +
      '(' +
      reNum +
      r'?(?:px)?)?(?:\s?|$)(?:$|\s)',
);

final Map<String, dynamic> shadowDefaultValues = {
  'color': 'rgb(0,0,0)',
  'blur': 0.0,
  'offsetX': 0.0,
  'offsetY': 0.0,
  'affectStroke': false,
  'includeDefaultValues': true,
  'nonScaling': false,
};

/// TS: `SerializedShadowOptions` (keys: color, blur, offsetX, offsetY,
/// affectStroke, nonScaling, type).
typedef SerializedShadowOptions = Map<String, dynamic>;

/// PORT NOTE: extends [CommonMethods] (TS: plain class) to get the
/// string-keyed property access used by `Object.assign(this, ...)`.
class Shadow extends CommonMethods {
  /// Shadow color
  /// @type String
  String color = 'rgb(0,0,0)';

  /// Shadow blur
  /// @type Number
  double blur = 0;

  /// Shadow horizontal offset
  /// @type Number
  double offsetX = 0;

  /// Shadow vertical offset
  /// @type Number
  double offsetY = 0;

  /// Whether the shadow should affect stroke operations
  /// @type Boolean
  bool affectStroke = false;

  /// Indicates whether toObject should include default values
  /// @type Boolean
  bool includeDefaultValues = true;

  /// When `false`, the shadow will scale with the object.
  /// When `true`, the shadow's offsetX, offsetY, and blur will not be affected by the object's scale.
  /// default to false
  /// @type Boolean
  bool nonScaling = false;

  late Object id;

  static Map<String, dynamic> ownDefaults = shadowDefaultValues;

  static const String classType = 'shadow';

  /// TS: `(this.constructor as typeof Shadow).type`
  String get constructorType => classType;

  /// @see http://fabric5.fabricjs.com/shadows|Shadow demo
  /// @param {Object|String} [options] Options object with any of color, blur, offsetX, offsetY properties or string (e.g. "rgba(0,0,0,0.2) 2px 2px 10px")
  Shadow([Object? arg0]) : super() {
    final Map<String, dynamic>? options = arg0 is String
        ? Shadow.parseShadow(arg0)
        : arg0 == null
            ? const <String, dynamic>{}
            : arg0 is Shadow
                // TS `Object.assign(this, shadowInstance)` copies its own
                // properties (e.g. `new Shadow(brush.shadow)`).
                ? <String, dynamic>{
                    'color': arg0.color,
                    'blur': arg0.blur,
                    'offsetX': arg0.offsetX,
                    'offsetY': arg0.offsetY,
                    'affectStroke': arg0.affectStroke,
                    'includeDefaultValues': arg0.includeDefaultValues,
                    'nonScaling': arg0.nonScaling,
                  }
                : Map<String, dynamic>.from(arg0 as Map);
    assign(Shadow.ownDefaults);
    assign(options);
    id = uid();
  }

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'color':
        return color;
      case 'blur':
        return blur;
      case 'offsetX':
        return offsetX;
      case 'offsetY':
        return offsetY;
      case 'affectStroke':
        return affectStroke;
      case 'includeDefaultValues':
        return includeDefaultValues;
      case 'nonScaling':
        return nonScaling;
      case 'id':
        return id;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'color':
        color = value.toString();
        break;
      case 'blur':
        blur = toDouble(value);
        break;
      case 'offsetX':
        offsetX = toDouble(value);
        break;
      case 'offsetY':
        offsetY = toDouble(value);
        break;
      case 'affectStroke':
        affectStroke = value == true;
        break;
      case 'includeDefaultValues':
        includeDefaultValues = value == true;
        break;
      case 'nonScaling':
        nonScaling = value == true;
        break;
      case 'id':
        id = value!;
        break;
      default:
        super.setProperty(key, value);
    }
  }

  @override
  bool hasProperty(String key) {
    switch (key) {
      case 'color':
      case 'blur':
      case 'offsetX':
      case 'offsetY':
      case 'affectStroke':
      case 'includeDefaultValues':
      case 'nonScaling':
      case 'id':
        return true;
      default:
        return super.hasProperty(key);
    }
  }

  /// @param {String} value Shadow value to parse
  /// @return {Object} Shadow object with color, offsetX, offsetY and blur
  static Map<String, dynamic> parseShadow(String value) {
    final shadowStr = value.trim();
    final match = _reOffsetsAndBlur.firstMatch(shadowStr);
    final values = <double>[
      if (match != null)
        for (var i = 0; i <= match.groupCount; i++)
          _orZero(parseFloat(match.group(i))),
    ];
    double at(int i) => i < values.length ? values[i] : 0;
    final offsetX = at(1), offsetY = at(2), blur = at(3);
    final replaced = shadowStr.replaceFirst(_reOffsetsAndBlur, '');
    final color = (replaced.isNotEmpty ? replaced : 'rgb(0,0,0)').trim();

    return {
      'color': color,
      'offsetX': offsetX,
      'offsetY': offsetY,
      'blur': blur,
    };
  }

  /// TS: `parseFloat(value) || 0`
  static double _orZero(double v) => v.isNaN || v == 0 ? 0 : v;

  /// Returns a string representation of an instance
  /// @see http://www.w3.org/TR/css-text-decor-3/#text-shadow
  /// @return {String} Returns CSS3 text-shadow declaration
  @override
  String toString() {
    return [offsetX, offsetY, blur, color].map(jsToString).join('px ');
  }

  /// Returns SVG representation of a shadow
  /// @param {FabricObject} object
  /// @return {String} SVG representation of a shadow
  String toSVG(FabricObject object) {
    final offset = rotateVector(
          Point(offsetX, offsetY),
          degreesToRadians(-object.angle),
        ),
        BLUR_BOX = 20,
        NUM_FRACTION_DIGITS = config.NUM_FRACTION_DIGITS,
        color = Color(this.color);
    double fBoxX = 40, fBoxY = 40;

    if (object.width != 0 &&
        !object.width.isNaN &&
        object.height != 0 &&
        !object.height.isNaN) {
      //http://www.w3.org/TR/SVG/filters.html#FilterEffectsRegion
      // we add some extra space to filter box to contain the blur ( 20 )
      fBoxX = toFixed(
                (offset.x.abs() + blur) / object.width,
                NUM_FRACTION_DIGITS,
              ) *
              100 +
          BLUR_BOX;
      fBoxY = toFixed(
                (offset.y.abs() + blur) / object.height,
                NUM_FRACTION_DIGITS,
              ) *
              100 +
          BLUR_BOX;
    }
    if (object.flipX) {
      offset.x *= -1;
    }
    if (object.flipY) {
      offset.y *= -1;
    }

    final n = jsNumToString;
    return '<filter id="SVGID_${escapeXml(jsToString(id))}" y="-${n(fBoxY)}%" height="${n(100 + 2 * fBoxY)}%" x="-${n(fBoxX)}%" width="${n(100 + 2 * fBoxX)}%" >\n\t<feGaussianBlur in="SourceAlpha" stdDeviation="${n(toFixed(blur != 0 && !blur.isNaN ? blur / 2 : 0, NUM_FRACTION_DIGITS))}"></feGaussianBlur>\n\t<feOffset dx="${n(toFixed(offset.x, NUM_FRACTION_DIGITS))}" dy="${n(toFixed(offset.y, NUM_FRACTION_DIGITS))}" result="oBlur" ></feOffset>\n\t<feFlood flood-color="${color.toRgb()}" flood-opacity="${n(color.getAlpha())}"/>\n\t<feComposite in2="oBlur" operator="in" />\n\t<feMerge>\n\t\t<feMergeNode></feMergeNode>\n\t\t<feMergeNode in="SourceGraphic"></feMergeNode>\n\t</feMerge>\n</filter>\n';
  }

  /// Returns object representation of a shadow
  /// @return {Object} Object representation of a shadow instance
  Map<String, dynamic> toObject() {
    final SerializedShadowOptions data = {
      'color': color,
      'blur': blur,
      'offsetX': offsetX,
      'offsetY': offsetY,
      'affectStroke': affectStroke,
      'nonScaling': nonScaling,
      'type': constructorType,
    };
    final defaults = Shadow.ownDefaults;
    return includeDefaultValues
        ? data
        : pickBy(data, (value, key, _) => value != defaults[key]);
  }

  /// [options] accepted for registry compatibility (`FromObjectFn`), ignored.
  static Future<Shadow> fromObject(
    Map<String, dynamic> options, [
    Map<String, dynamic>? _,
  ]) async {
    return Shadow(options);
  }
}
