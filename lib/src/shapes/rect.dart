// Port of fabric.js `src/shapes/Rect.ts`.

import 'dart:math' as math;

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

final Map<String, dynamic> rectDefaultValues = <String, dynamic>{
  'rx': 0.0,
  'ry': 0.0,
};

const List<String> RECT_PROPS = ['rx', 'ry'];

class Rect extends FabricObject {
  /// Horizontal border radius
  /// @type Number
  double rx = 0;

  /// Vertical border radius
  /// @type Number
  double ry = 0;

  static const String classType = 'Rect';
  @override
  String get constructorType => classType;

  static List<String> cacheProperties = [
    ...FabricObject.cacheProperties,
    ...RECT_PROPS,
  ];
  @override
  List<String> get constructorCacheProperties => Rect.cacheProperties;

  /// TS: inherited `static customProperties`. Assigning `Rect.customProperties`
  /// in TS creates an own static that shadows the inherited one; reading it
  /// before that returns the base class list.
  static List<String>? _customProperties;
  static List<String> get customProperties =>
      _customProperties ?? FabricObject.customProperties;
  static set customProperties(List<String> value) => _customProperties = value;
  @override
  List<String> get constructorCustomProperties => Rect.customProperties;

  static Map<String, dynamic> ownDefaults = rectDefaultValues;
  @override
  Map<String, dynamic> get constructorOwnDefaults => Rect.ownDefaults;

  static Map<String, dynamic> getDefaults() => {
        ...FabricObject.getDefaults(),
        ...Rect.ownDefaults,
      };
  @override
  Map<String, dynamic> constructorGetDefaults() => Rect.getDefaults();

  /// Constructor
  /// @param {Object} [options] Options object
  Rect([Map<String, dynamic>? options]) : super() {
    assign(Rect.ownDefaults);
    setOptions(options);
    $initRxRy();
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

  /// Initializes rx/ry attributes
  /// @private
  void $initRxRy() {
    final rx = this.rx, ry = this.ry;
    if (rx != 0 && ry == 0) {
      this.ry = rx;
    } else if (ry != 0 && rx == 0) {
      this.rx = ry;
    }
  }

  /// @private
  /// @param {CanvasRenderingContext2D} ctx Context to render on
  @override
  void $render(web.CanvasRenderingContext2D ctx) {
    final w = width, h = height;
    final x = -w / 2;
    final y = -h / 2;
    final rx = _truthy(this.rx) ? math.min(this.rx, w / 2) : 0.0;
    final ry = _truthy(this.ry) ? math.min(this.ry, h / 2) : 0.0;
    final isRounded = rx != 0 || ry != 0;

    ctx.beginPath();

    ctx.moveTo(x + rx, y);

    ctx.lineTo(x + w - rx, y);
    if (isRounded) {
      ctx.bezierCurveTo(
        x + w - kRect * rx,
        y,
        x + w,
        y + kRect * ry,
        x + w,
        y + ry,
      );
    }

    ctx.lineTo(x + w, y + h - ry);
    if (isRounded) {
      ctx.bezierCurveTo(
        x + w,
        y + h - kRect * ry,
        x + w - kRect * rx,
        y + h,
        x + w - rx,
        y + h,
      );
    }

    ctx.lineTo(x + rx, y + h);
    if (isRounded) {
      ctx.bezierCurveTo(
        x + kRect * rx,
        y + h,
        x,
        y + h - kRect * ry,
        x,
        y + h - ry,
      );
    }

    ctx.lineTo(x, y + ry);
    if (isRounded) {
      ctx.bezierCurveTo(x, y + kRect * ry, x + kRect * rx, y, x + rx, y);
    }

    ctx.closePath();

    $renderPaintInOrder(ctx);
  }

  /// Returns object representation of an instance
  /// @param {Array} [propertiesToInclude] Any properties that you might want to additionally include in the output
  /// @return {Object} object representation of an instance
  @override
  Map<String, dynamic> toObject([List<String> propertiesToInclude = const []]) {
    return super.toObject([...RECT_PROPS, ...propertiesToInclude]);
  }

  /// Returns svg representation of an instance
  /// @return {Array} an array of strings with the specific svg representation
  /// of the instance
  @override
  List<String> $toSVG([TSVGReviver? reviver]) {
    return [
      '<rect ',
      'COMMON_PARTS',
      'x="${jsNumToString(-width / 2)}" y="${jsNumToString(-height / 2)}" rx="${escapeXml(jsNumToString(rx))}" ry="${escapeXml(jsNumToString(ry))}" width="${escapeXml(jsNumToString(width))}" height="${escapeXml(jsNumToString(height))}" />\n',
    ];
  }

  /// List of attribute names to account for when parsing SVG element (used by `Rect.fromElement`)
  /// @see: http://www.w3.org/TR/SVG/shapes.html#RectElement
  static List<String> ATTRIBUTE_NAMES = [
    ...SHARED_ATTRIBUTES,
    'x',
    'y',
    'rx',
    'ry',
    'width',
    'height',
  ];

  /* _FROM_SVG_START_ */

  /// Returns {@link Rect} instance from an SVG element
  /// @param {HTMLElement} element Element to parse
  /// @param {Object} [options] Options object
  static Future<Rect> fromElement(
    web.Element element, [
    Map<String, dynamic>? options,
    Map<String, dynamic>? cssRules,
  ]) async {
    final restOfparsedAttributes =
        parseAttributes(element, Rect.ATTRIBUTE_NAMES, _cssRules(cssRules));
    final left = restOfparsedAttributes.remove('left') ?? 0;
    final top = restOfparsedAttributes.remove('top') ?? 0;
    final width = restOfparsedAttributes.remove('width') ?? 0;
    final height = restOfparsedAttributes.remove('height') ?? 0;
    final visible = restOfparsedAttributes.remove('visible') ?? true;

    return Rect({
      ...?options,
      ...restOfparsedAttributes,
      'left': left,
      'top': top,
      'width': width,
      'height': height,
      'visible': jsTruthy(visible) && jsTruthy(width) && jsTruthy(height),
    });
  }

  /* _FROM_SVG_END_ */

  static Future<Rect> fromObject(Map<String, dynamic> object,
          [Map<String, dynamic>? options]) =>
      BaseFabricObject.$fromObject<Rect>(object,
          options: options, create: (o) => Rect(o));
}

bool _truthy(double v) => v != 0 && !v.isNaN;

CSSRules? _cssRules(Map<String, dynamic>? rules) {
  if (rules == null || rules is CSSRules) return rules as CSSRules?;
  return rules.map((k, v) => MapEntry(k, Map<String, String>.from(v as Map)));
}
