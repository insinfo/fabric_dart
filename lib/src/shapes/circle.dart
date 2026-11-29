// Port of fabric.js `src/shapes/Circle.ts`.

import 'package:web/web.dart' as web;

import '../common_methods.dart';
import '../constants.dart';
import '../parser/attributes.dart';
import '../parser/parse_attributes.dart';
import '../parser/typedefs.dart';
import '../parser/js_compat.dart';
import '../typedefs.dart';
import '../util/lang_string.dart';
import '../util/misc/cos.dart';
import '../util/misc/radians_degrees_conversion.dart';
import '../util/misc/sin.dart';
import 'object/fabric_object.dart';
import 'object/object.dart';

const List<String> CIRCLE_PROPS = [
  'radius',
  'startAngle',
  'endAngle',
  'counterClockwise',
];

final Map<String, dynamic> circleDefaultValues = <String, dynamic>{
  'radius': 0.0,
  'startAngle': 0.0,
  'endAngle': 360.0,
  'counterClockwise': false,
};

class Circle extends FabricObject {
  /// Radius of this circle
  /// @type Number
  /// @default 0
  double radius = 0;

  /// Angle for the start of the circle, in degrees.
  /// @type TDegree 0 - 359
  /// @default 0
  double startAngle = 0;

  /// Angle for the end of the circle, in degrees
  /// @type TDegree 1 - 360
  /// @default 360
  double endAngle = 360;

  /// Orientation for the direction of the circle.
  /// Setting to true will switch the arc of the circle to traverse from startAngle to endAngle in a counter-clockwise direction.
  /// Note: this will only change how the circle is drawn, and does not affect rotational transformation.
  /// @default false
  bool counterClockwise = false;

  static const String classType = 'Circle';
  @override
  String get constructorType => classType;

  static List<String> cacheProperties = [
    ...FabricObject.cacheProperties,
    ...CIRCLE_PROPS,
  ];
  @override
  List<String> get constructorCacheProperties => Circle.cacheProperties;

  static Map<String, dynamic> ownDefaults = circleDefaultValues;
  @override
  Map<String, dynamic> get constructorOwnDefaults => Circle.ownDefaults;

  static Map<String, dynamic> getDefaults() => {
        ...FabricObject.getDefaults(),
        ...Circle.ownDefaults,
      };
  @override
  Map<String, dynamic> constructorGetDefaults() => Circle.getDefaults();

  /// Constructor
  /// @param {Object} [options] Options object
  Circle([Map<String, dynamic>? options]) : super() {
    assign(Circle.ownDefaults);
    setOptions(options);
  }

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'radius':
        return radius;
      case 'startAngle':
        return startAngle;
      case 'endAngle':
        return endAngle;
      case 'counterClockwise':
        return counterClockwise;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'radius':
        radius = toDouble(value);
        break;
      case 'startAngle':
        startAngle = toDouble(value);
        break;
      case 'endAngle':
        endAngle = toDouble(value);
        break;
      case 'counterClockwise':
        counterClockwise = identical(value, true);
        break;
      default:
        super.setProperty(key, value);
    }
  }

  /// @private
  /// @param {String} key
  /// @param {*} value
  @override
  dynamic $set(String key, Object? value) {
    super.$set(key, value);

    if (key == 'radius') {
      setRadius(toDouble(value));
    }

    return this;
  }

  /// @private
  /// @param {CanvasRenderingContext2D} ctx context to render on
  @override
  void $render(web.CanvasRenderingContext2D ctx) {
    ctx.beginPath();
    ctx.arc(
      0,
      0,
      radius,
      degreesToRadians(startAngle),
      degreesToRadians(endAngle),
      counterClockwise,
    );
    $renderPaintInOrder(ctx);
  }

  /// Returns horizontal radius of an object (according to how an object is scaled)
  /// @return {Number}
  double getRadiusX() {
    return toDouble(get('radius')) * toDouble(get(SCALE_X));
  }

  /// Returns vertical radius of an object (according to how an object is scaled)
  /// @return {Number}
  double getRadiusY() {
    return toDouble(get('radius')) * toDouble(get(SCALE_Y));
  }

  /// Sets radius of an object (and updates width accordingly)
  void setRadius(double value) {
    radius = value;
    set({'width': value * 2, 'height': value * 2});
  }

  /// Returns object representation of an instance
  /// @param {Array} [propertiesToInclude] Any properties that you might want to additionally include in the output
  /// @return {Object} object representation of an instance
  @override
  Map<String, dynamic> toObject([List<String> propertiesToInclude = const []]) {
    return super.toObject([...CIRCLE_PROPS, ...propertiesToInclude]);
  }

  /* _TO_SVG_START_ */

  /// Returns svg representation of an instance
  /// @return {Array} an array of strings with the specific svg representation
  /// of the instance
  @override
  List<String> $toSVG([TSVGReviver? reviver]) {
    final radius = this.radius,
        startAngle = this.startAngle,
        endAngle = this.endAngle;
    // JS `%` keeps the sign of the dividend.
    final angle = (endAngle - startAngle).remainder(360);

    if (angle == 0) {
      return [
        '<circle ',
        'COMMON_PARTS',
        'cx="0" cy="0" ',
        'r="',
        escapeXml(jsNumToString(radius)),
        '" />\n',
      ];
    } else {
      final start = degreesToRadians(startAngle),
          end = degreesToRadians(endAngle),
          startX = cos(start) * radius,
          startY = sin(start) * radius,
          endX = cos(end) * radius,
          endY = sin(end) * radius,
          largeFlag = angle > 180 ? 1 : 0,
          sweepFlag = counterClockwise ? 0 : 1;
      return [
        '<path d="M ${jsNumToString(startX)} ${jsNumToString(startY)} A ${jsNumToString(radius)} ${jsNumToString(radius)} 0 $largeFlag $sweepFlag ${jsNumToString(endX)} ${jsNumToString(endY)}" ',
        'COMMON_PARTS',
        ' />\n',
      ];
    }
  }
  /* _TO_SVG_END_ */

  /* _FROM_SVG_START_ */
  /// List of attribute names to account for when parsing SVG element (used by {@link Circle.fromElement})
  /// @see: http://www.w3.org/TR/SVG/shapes.html#CircleElement
  static List<String> ATTRIBUTE_NAMES = ['cx', 'cy', 'r', ...SHARED_ATTRIBUTES];

  /// Returns {@link Circle} instance from an SVG element
  /// @param {HTMLElement | SVGElement} element Element to parse
  /// @param {Object} [options] Partial Circle object to default missing properties on the element.
  /// @throws {Error} If value of `r` attribute is missing or invalid
  static Future<Circle> fromElement(
    web.Element element, [
    Map<String, dynamic>? options,
    Map<String, dynamic>? cssRules,
  ]) async {
    final otherParsedAttributes =
        parseAttributes(element, Circle.ATTRIBUTE_NAMES, _cssRules(cssRules));
    final left = toDouble(otherParsedAttributes.remove('left') ?? 0);
    final top = toDouble(otherParsedAttributes.remove('top') ?? 0);
    final radius = toDouble(otherParsedAttributes.remove('radius') ?? 0);

    // this probably requires to be fixed for default origins not being top/left.

    return Circle({
      ...otherParsedAttributes,
      'radius': radius,
      'left': left - radius,
      'top': top - radius,
    });
  }

  /* _FROM_SVG_END_ */

  /// @todo how do we declare this??
  static Future<Circle> fromObject(Map<String, dynamic> object,
          [Map<String, dynamic>? options]) =>
      BaseFabricObject.$fromObject<Circle>(object,
          options: options, create: (o) => Circle(o));
}

CSSRules? _cssRules(Map<String, dynamic>? rules) {
  if (rules == null || rules is CSSRules) return rules as CSSRules?;
  return rules.map((k, v) => MapEntry(k, Map<String, String>.from(v as Map)));
}
