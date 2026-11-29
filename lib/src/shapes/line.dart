// Port of fabric.js `src/shapes/Line.ts`.

import 'dart:js_interop';

import 'package:web/web.dart' as web;

import '../common_methods.dart';
import '../constants.dart';
import '../parser/attributes.dart';
import '../parser/js_compat.dart';
import '../parser/parse_attributes.dart';
import '../parser/typedefs.dart';
import '../point.dart';
import '../typedefs.dart';
import '../util/misc/bounding_box_from_points.dart';
import '../util/type_assertions.dart';
import 'object/fabric_object.dart';
import 'object/object.dart';

// @TODO this code is terrible and Line should be a special case of polyline.

const List<String> coordProps = ['x1', 'x2', 'y1', 'y2'];

/// TS: `interface UniqueLineProps { x1; x2; y1; y2 }`
class UniqueLineProps {
  UniqueLineProps({
    required this.x1,
    required this.x2,
    required this.y1,
    required this.y2,
  });

  double x1;
  double x2;
  double y1;
  double y2;

  Map<String, dynamic> toMap() => {'x1': x1, 'x2': x2, 'y1': y1, 'y2': y2};
}

/// A Class to draw a line
/// A bunch of methods will be added to Polyline to handle the line case
/// The line class is very strange to work with, is all special, it hardly aligns
/// to what a developer want everytime there is an angle
/// @deprecated
class Line extends FabricObject {
  /// x value or first line edge
  /// @type number
  double x1 = 0;

  /// y value or first line edge
  /// @type number
  double y1 = 0;

  /// x value or second line edge
  /// @type number
  double x2 = 0;

  /// y value or second line edge
  /// @type number
  double y2 = 0;

  static const String classType = 'Line';
  @override
  String get constructorType => classType;

  static List<String> cacheProperties = [
    ...FabricObject.cacheProperties,
    ...coordProps,
  ];
  @override
  List<String> get constructorCacheProperties => Line.cacheProperties;

  /// TS: inherited `FabricObject.getDefaults()` (statics are not inherited in Dart).
  static Map<String, dynamic> getDefaults() => FabricObject.getDefaults();

  /// Constructor
  /// @param {Array} [points] Array of points
  /// @param {Object} [options] Options object
  /// @return {Line} thisArg
  Line([List<double>? points, Map<String, dynamic>? options]) : super() {
    points ??= const [0, 0, 0, 0];
    options ??= <String, dynamic>{};
    final x1 = points[0], y1 = points[1], x2 = points[2], y2 = points[3];
    // TS: `Object.assign(this, Line.ownDefaults)` -> Line inherits the
    // FabricObject static `ownDefaults`.
    assign(FabricObject.ownDefaults);
    setOptions(options);
    this.x1 = x1;
    this.x2 = x2;
    this.y1 = y1;
    this.y2 = y2;
    $setWidthHeight();
    final left = options['left'], top = options['top'];
    if (left is num) set(LEFT, left.toDouble());
    if (top is num) set(TOP, top.toDouble());
  }

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'x1':
        return x1;
      case 'y1':
        return y1;
      case 'x2':
        return x2;
      case 'y2':
        return y2;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'x1':
        x1 = toDouble(value);
        break;
      case 'y1':
        y1 = toDouble(value);
        break;
      case 'x2':
        x2 = toDouble(value);
        break;
      case 'y2':
        y2 = toDouble(value);
        break;
      default:
        super.setProperty(key, value);
    }
  }

  /// @private
  /// @param {Object} [options] Options
  void $setWidthHeight() {
    final x1 = this.x1, y1 = this.y1, x2 = this.x2, y2 = this.y2;
    width = (x2 - x1).abs();
    height = (y2 - y1).abs();
    final bbox = makeBoundingBoxFromPoints([
      Point(x1, y1),
      Point(x2, y2),
    ]);
    final position =
        Point(bbox.left + bbox.width / 2, bbox.top + bbox.height / 2);
    setPositionByOrigin(position, CENTER, CENTER);
  }

  /// @private
  /// @param {String} key
  /// @param {*} value
  @override
  dynamic $set(String key, Object? value) {
    super.$set(key, value);
    if (coordProps.contains(key)) {
      // this doesn't make sense very much, since setting x1 when top or left
      // are already set, is just going to show a strange result since the
      // line will move way more than the developer expect.
      // in fabric5 it worked only when the line didn't have extra transformations,
      // in fabric6 too. With extra transform they behave bad in different ways.
      // This needs probably a good rework or a tutorial if you have to create a dynamic line
      $setWidthHeight();
    }
    return this;
  }

  /// @private
  /// @param {CanvasRenderingContext2D} ctx Context to render on
  @override
  void $render(web.CanvasRenderingContext2D ctx) {
    ctx.beginPath();

    final p = calcLinePoints();
    ctx.moveTo(p.x1, p.y1);
    ctx.lineTo(p.x2, p.y2);

    ctx.lineWidth = strokeWidth;

    // TODO: test this
    // make sure setting "fill" changes color of a line
    // (by copying fillStyle to strokeStyle, since line is stroked, not filled)
    final origStrokeStyle = ctx.strokeStyle;
    final stroke = this.stroke;
    if (isFiller(stroke)) {
      ctx.strokeStyle = (stroke as dynamic).toLive(ctx) as JSAny;
    } else {
      ctx.strokeStyle =
          stroke != null ? (stroke as String).toJS : ctx.fillStyle;
    }
    if (stroke != null && stroke != '') {
      $renderStroke(ctx);
    }
    ctx.strokeStyle = origStrokeStyle;
  }

  /// This function is an helper for svg import. it returns the center of the object in the svg
  /// untransformed coordinates
  /// @private
  /// @return {Point} center point from element coordinates
  @override
  Point $findCenterFromElement() {
    return Point((x1 + x2) / 2, (y1 + y2) / 2);
  }

  /// Returns object representation of an instance
  /// @param {Array} [propertiesToInclude] Any properties that you might want to additionally include in the output
  /// @return {Object} object representation of an instance
  @override
  Map<String, dynamic> toObject([List<String> propertiesToInclude = const []]) {
    // PORT NOTE (perf): the fresh map returned by super is extended in
    // place (same keys and order as the TS spread).
    return super.toObject(propertiesToInclude)
      ..addAll(calcLinePoints().toMap());
  }

  /*
   * Calculate object dimensions from its properties
   * @private
   */
  @override
  Point $getNonTransformedDimensions() {
    final dim = super.$getNonTransformedDimensions();
    if (strokeLineCap == 'butt') {
      if (width == 0) {
        dim.y -= strokeWidth;
      }
      if (height == 0) {
        dim.x -= strokeWidth;
      }
    }
    return dim;
  }

  /// Recalculates line points given width and height
  /// Those points are simply placed around the center,
  /// This is not useful outside internal render functions and svg output
  /// Is not meant to be for the developer.
  /// @private
  UniqueLineProps calcLinePoints() {
    final _x1 = x1, _x2 = x2, _y1 = y1, _y2 = y2;
    final xMult = _x1 <= _x2 ? -0.5 : 0.5, yMult = _y1 <= _y2 ? -0.5 : 0.5;

    return UniqueLineProps(
      x1: xMult * width,
      x2: xMult * -width,
      y1: yMult * height,
      y2: yMult * -height,
    );
  }

  /* _FROM_SVG_START_ */

  /// Returns svg representation of an instance
  /// @return {Array} an array of strings with the specific svg representation
  /// of the instance
  @override
  List<String> $toSVG([TSVGReviver? reviver]) {
    final p = calcLinePoints();
    return [
      '<line ',
      'COMMON_PARTS',
      'x1="${jsNumToString(p.x1)}" y1="${jsNumToString(p.y1)}" x2="${jsNumToString(p.x2)}" y2="${jsNumToString(p.y2)}" />\n',
    ];
  }

  /// List of attribute names to account for when parsing SVG element (used by {@link Line.fromElement})
  /// @see http://www.w3.org/TR/SVG/shapes.html#LineElement
  static List<String> ATTRIBUTE_NAMES = [...SHARED_ATTRIBUTES, ...coordProps];

  /// Returns Line instance from an SVG element
  /// @param {HTMLElement | SVGElement} element Element to parse
  /// @param {Object} [options] Options object
  /// @param {Function} [callback] callback function invoked after parsing
  static Future<Line> fromElement(
    web.Element element, [
    Map<String, dynamic>? options,
    Map<String, dynamic>? cssRules,
  ]) async {
    final parsedAttributes =
        parseAttributes(element, Line.ATTRIBUTE_NAMES, _cssRules(cssRules));
    final x1 = toDouble(parsedAttributes.remove('x1') ?? 0),
        y1 = toDouble(parsedAttributes.remove('y1') ?? 0),
        x2 = toDouble(parsedAttributes.remove('x2') ?? 0),
        y2 = toDouble(parsedAttributes.remove('y2') ?? 0);
    return Line([x1, y1, x2, y2], parsedAttributes);
  }

  /* _FROM_SVG_END_ */

  /// Returns Line instance from an object representation
  /// @param {Object} object Object to create an instance from
  /// @returns {Promise<Line>}
  ///
  /// PORT NOTE: like in TS, [options] is not forwarded to `_fromObject`
  /// (TS signature only accepts the object).
  static Future<Line> fromObject(Map<String, dynamic> object,
      [Map<String, dynamic>? options]) {
    final rest = Map<String, dynamic>.of(object);
    final x1 = rest.remove('x1'),
        y1 = rest.remove('y1'),
        x2 = rest.remove('x2'),
        y2 = rest.remove('y2');
    return BaseFabricObject.$fromObject<Line>(
      {
        ...rest,
        'points': [x1, y1, x2, y2],
      },
      extraParam: 'points',
      createWithExtra: (extra, o) => Line(
          (extra as List).map((e) => toDoubleOrNull(e) ?? double.nan).toList(),
          o),
    );
  }
}

CSSRules? _cssRules(Map<String, dynamic>? rules) {
  if (rules == null || rules is CSSRules) return rules as CSSRules?;
  return rules.map((k, v) => MapEntry(k, Map<String, String>.from(v as Map)));
}
