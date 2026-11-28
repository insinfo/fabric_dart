// Port of fabric.js `src/shapes/Ellipse.ts`.

import 'package:web/web.dart' as web;

import '../common_methods.dart';
import '../constants.dart';
import '../parser/attributes.dart';
import '../parser/parse_attributes.dart';
import '../parser/typedefs.dart';
import '../parser/js_compat.dart';
import '../typedefs.dart';
import '../util/lang_string.dart';
import 'object/fabric_object.dart';
import 'object/object.dart';

final Map<String, dynamic> ellipseDefaultValues = <String, dynamic>{
  'rx': 0.0,
  'ry': 0.0,
};

const List<String> ELLIPSE_PROPS = ['rx', 'ry'];

class Ellipse extends FabricObject {
  /// Horizontal radius
  /// @type Number
  double rx = 0;

  /// Vertical radius
  /// @type Number
  double ry = 0;

  static const String classType = 'Ellipse';
  @override
  String get constructorType => classType;

  static List<String> cacheProperties = [
    ...FabricObject.cacheProperties,
    ...ELLIPSE_PROPS,
  ];
  @override
  List<String> get constructorCacheProperties => Ellipse.cacheProperties;

  static Map<String, dynamic> ownDefaults = ellipseDefaultValues;
  @override
  Map<String, dynamic> get constructorOwnDefaults => Ellipse.ownDefaults;

  static Map<String, dynamic> getDefaults() => {
        ...FabricObject.getDefaults(),
        ...Ellipse.ownDefaults,
      };
  @override
  Map<String, dynamic> constructorGetDefaults() => Ellipse.getDefaults();

  /// Constructor
  /// @param {Object} [options] Options object
  Ellipse([Map<String, dynamic>? options]) : super() {
    assign(Ellipse.ownDefaults);
    setOptions(options);
  }

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'rx':
        return rx;
      case 'ry':
        return ry;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'rx':
        rx = toDouble(value);
        break;
      case 'ry':
        ry = toDouble(value);
        break;
      default:
        super.setProperty(key, value);
    }
  }

  /// @private
  /// @param {String} key
  /// @param {*} value
  /// @return {Ellipse} thisArg
  @override
  dynamic $set(String key, Object? value) {
    super.$set(key, value);
    switch (key) {
      case 'rx':
        rx = toDouble(value);
        set('width', toDouble(value) * 2);
        break;

      case 'ry':
        ry = toDouble(value);
        set('height', toDouble(value) * 2);
        break;
    }
    return this;
  }

  /// Returns horizontal radius of an object (according to how an object is scaled)
  /// @return {Number}
  double getRx() {
    return toDouble(get('rx')) * toDouble(get(SCALE_X));
  }

  /// Returns Vertical radius of an object (according to how an object is scaled)
  /// @return {Number}
  double getRy() {
    return toDouble(get('ry')) * toDouble(get(SCALE_Y));
  }

  /// Returns object representation of an instance
  /// @param {Array} [propertiesToInclude] Any properties that you might want to additionally include in the output
  /// @return {Object} object representation of an instance
  @override
  Map<String, dynamic> toObject([List<String> propertiesToInclude = const []]) {
    return super.toObject([...ELLIPSE_PROPS, ...propertiesToInclude]);
  }

  /// Returns svg representation of an instance
  /// @return {Array} an array of strings with the specific svg representation
  /// of the instance
  @override
  List<String> $toSVG([TSVGReviver? reviver]) {
    return [
      '<ellipse ',
      'COMMON_PARTS',
      'cx="0" cy="0" rx="${escapeXml(jsNumToString(rx))}" ry="${escapeXml(jsNumToString(ry))}" />\n',
    ];
  }

  /// @private
  /// @param {CanvasRenderingContext2D} ctx context to render on
  @override
  void $render(web.CanvasRenderingContext2D ctx) {
    ctx.beginPath();
    ctx.save();
    ctx.transform(1, 0, 0, ry / rx, 0, 0);
    ctx.arc(0, 0, rx, 0, twoMathPi, false);
    ctx.restore();
    $renderPaintInOrder(ctx);
  }

  /* _FROM_SVG_START_ */

  /// List of attribute names to account for when parsing SVG element (used by {@link Ellipse.fromElement})
  /// @see http://www.w3.org/TR/SVG/shapes.html#EllipseElement
  static List<String> ATTRIBUTE_NAMES = [
    ...SHARED_ATTRIBUTES,
    'cx',
    'cy',
    'rx',
    'ry',
  ];

  /// Returns {@link Ellipse} instance from an SVG element
  /// @param {HTMLElement | SVGElement} element Element to parse
  /// @return {Ellipse}
  static Future<Ellipse> fromElement(
    web.Element element, [
    Map<String, dynamic>? options,
    Map<String, dynamic>? cssRules,
  ]) async {
    final parsedAttributes =
        parseAttributes(element, Ellipse.ATTRIBUTE_NAMES, _cssRules(cssRules));

    // JS: `(parsedAttributes.left || 0) - parsedAttributes.rx`
    // (a missing rx gives NaN in JS).
    parsedAttributes['left'] = toDouble(parsedAttributes['left']) -
        toDouble(parsedAttributes['rx'], double.nan);
    parsedAttributes['top'] = toDouble(parsedAttributes['top']) -
        toDouble(parsedAttributes['ry'], double.nan);
    return Ellipse(parsedAttributes);
  }

  /* _FROM_SVG_END_ */

  static Future<Ellipse> fromObject(Map<String, dynamic> object,
          [Map<String, dynamic>? options]) =>
      BaseFabricObject.$fromObject<Ellipse>(object,
          options: options, create: (o) => Ellipse(o));
}

CSSRules? _cssRules(Map<String, dynamic>? rules) {
  if (rules == null || rules is CSSRules) return rules as CSSRules?;
  return rules.map((k, v) => MapEntry(k, Map<String, String>.from(v as Map)));
}
