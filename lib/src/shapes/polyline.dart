// Port of fabric.js `src/shapes/Polyline.ts`.

import 'dart:math' as math;

import 'package:web/web.dart' as web;

import '../common_methods.dart';
import '../config.dart';
import '../constants.dart';
import '../parser/attributes.dart';
import '../parser/js_compat.dart';
import '../parser/parse_attributes.dart';
import '../parser/typedefs.dart';
import '../parser/parse_points_attribute.dart';
import '../point.dart';
import '../typedefs.dart';
import '../util/lang_string.dart';
import '../util/misc/bounding_box_from_points.dart';
import '../util/misc/matrix.dart';
import '../util/misc/project_stroke/index.dart';
import '../util/misc/radians_degrees_conversion.dart';
import '../util/misc/to_fixed.dart';
import 'object/fabric_object.dart';
import 'object/object.dart';

final Map<String, dynamic> polylineDefaultValues = <String, dynamic>{
  /// @deprecated transient option soon to be removed in favor of a different design
  'exactBoundingBox': false,
};

/// Return value of [Polyline.$calcDimensions] (TS anonymous object type:
/// `TBBox & { pathOffset, strokeOffset, strokeDiff }`).
class TPolylineDimensions extends TBBox {
  TPolylineDimensions({
    required super.left,
    required super.top,
    required super.width,
    required super.height,
    required this.pathOffset,
    required this.strokeOffset,
    required this.strokeDiff,
  });

  Point pathOffset;
  Point strokeOffset;
  Point strokeDiff;
}

class Polyline extends FabricObject {
  /// Points array
  /// @type Array
  List<XY> points = <XY>[];

  /// WARNING: Feature in progress
  /// Calculate the exact bounding box taking in account strokeWidth on acute angles
  /// this will be turned to true by default on fabric 6.0
  /// maybe will be left in as an optimization since calculations may be slow
  /// @deprecated transient option soon to be removed in favor of a different design
  /// @type Boolean
  /// @default false
  bool exactBoundingBox = false;

  /// TS: `private initialized: true | undefined`
  bool _initialized = false;

  static Map<String, dynamic> ownDefaults = polylineDefaultValues;
  @override
  Map<String, dynamic> get constructorOwnDefaults => Polyline.ownDefaults;

  static const String classType = 'Polyline';
  @override
  String get constructorType => classType;

  static Map<String, dynamic> getDefaults() => {
        ...FabricObject.getDefaults(),
        ...Polyline.ownDefaults,
      };
  @override
  Map<String, dynamic> constructorGetDefaults() => Polyline.getDefaults();

  /// A list of properties that if changed trigger a recalculation of dimensions
  /// @todo check if you really need to recalculate for all cases
  static List<String> layoutProperties = [
    SKEW_X,
    SKEW_Y,
    'strokeLineCap',
    'strokeLineJoin',
    'strokeMiterLimit',
    'strokeWidth',
    'strokeUniform',
    'points',
  ];
  List<String> get constructorLayoutProperties => Polyline.layoutProperties;

  Point pathOffset = Point();

  Point strokeOffset = Point();

  static List<String> cacheProperties = [
    ...FabricObject.cacheProperties,
    'points',
  ];
  @override
  List<String> get constructorCacheProperties => Polyline.cacheProperties;

  Point strokeDiff = Point();

  /// Constructor
  /// @param {Array} points Array of points (where each point is an object with x and y)
  /// @param {Object} [options] Options object
  /// @return {Polyline} thisArg
  /// @example
  /// var poly = new Polyline([
  ///     { x: 10, y: 10 },
  ///     { x: 50, y: 30 },
  ///     { x: 40, y: 70 },
  ///     { x: 60, y: 50 },
  ///     { x: 100, y: 150 },
  ///     { x: 40, y: 100 }
  ///   ], {
  ///   stroke: 'red',
  ///   left: 100,
  ///   top: 100
  /// });
  Polyline(List<XY> points, [Map<String, dynamic>? options]) : super() {
    options ??= <String, dynamic>{};
    assign(Polyline.ownDefaults);
    setOptions(options);
    this.points = points;
    final left = options['left'], top = options['top'];
    _initialized = true;
    setBoundingBox(true);
    if (left is num) set(LEFT, left.toDouble());
    if (top is num) set(TOP, top.toDouble());
  }

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'points':
        return points;
      case 'exactBoundingBox':
        return exactBoundingBox;
      case 'initialized':
        return _initialized ? true : null;
      case 'pathOffset':
        return pathOffset;
      case 'strokeOffset':
        return strokeOffset;
      case 'strokeDiff':
        return strokeDiff;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'points':
        points = toXYList(value);
        break;
      case 'exactBoundingBox':
        exactBoundingBox = identical(value, true);
        break;
      case 'initialized':
        _initialized = identical(value, true);
        break;
      case 'pathOffset':
        pathOffset = _toPoint(value);
        break;
      case 'strokeOffset':
        strokeOffset = _toPoint(value);
        break;
      case 'strokeDiff':
        strokeDiff = _toPoint(value);
        break;
      default:
        super.setProperty(key, value);
    }
  }

  bool isOpen() {
    return true;
  }

  List<TProjection> _projectStrokeOnPoints(
      TProjectStrokeOnPointsOptions options) {
    return projectStrokeOnPoints(points, options, isOpen());
  }

  /// Calculate the polygon bounding box
  /// @private
  TPolylineDimensions $calcDimensions([Map<String, dynamic>? options]) {
    final opts = <String, dynamic>{
      'scaleX': scaleX,
      'scaleY': scaleY,
      'skewX': skewX,
      'skewY': skewY,
      'strokeLineCap': strokeLineCap,
      'strokeLineJoin': strokeLineJoin,
      'strokeMiterLimit': strokeMiterLimit,
      'strokeUniform': strokeUniform,
      'strokeWidth': strokeWidth,
      ...?options,
    };
    final List<XY> points = exactBoundingBox
        ? _projectStrokeOnPoints(
            TProjectStrokeOnPointsOptions(
              strokeWidth: toDouble(opts['strokeWidth']),
              strokeLineCap: opts['strokeLineCap'] as String,
              strokeLineJoin: opts['strokeLineJoin'] as String,
              strokeMiterLimit: toDouble(opts['strokeMiterLimit']),
              strokeUniform: opts['strokeUniform'] == true,
              scaleX: toDouble(opts['scaleX']),
              scaleY: toDouble(opts['scaleY']),
              skewX: toDouble(opts['skewX']),
              skewY: toDouble(opts['skewY']),
            ),
          ).map<XY>((projection) => projection.projectedPoint).toList()
        : this.points;
    if (points.isEmpty) {
      return TPolylineDimensions(
        left: 0,
        top: 0,
        width: 0,
        height: 0,
        pathOffset: Point(),
        strokeOffset: Point(),
        strokeDiff: Point(),
      );
    }
    final bbox = makeBoundingBoxFromPoints(points),
        // Remove scale effect, since it's applied after
        matrix = calcDimensionsMatrix(
            TComposeMatrixArgs.fromMap({...opts, 'scaleX': 1, 'scaleY': 1})),
        bboxNoStroke = makeBoundingBoxFromPoints(
          this.points.map<XY>((p) => transformPoint(p, matrix, true)).toList(),
        ),
        scale = Point(scaleX, scaleY);
    var offsetX = bbox.left + bbox.width / 2,
        offsetY = bbox.top + bbox.height / 2;
    if (exactBoundingBox) {
      offsetX = offsetX - offsetY * math.tan(degreesToRadians(skewX));
      // Order of those assignments is important.
      // offsetY relies on offsetX being already changed by the line above
      offsetY = offsetY - offsetX * math.tan(degreesToRadians(skewY));
    }

    return TPolylineDimensions(
      left: bbox.left,
      top: bbox.top,
      width: bbox.width,
      height: bbox.height,
      pathOffset: Point(offsetX, offsetY),
      strokeOffset: Point(bboxNoStroke.left, bboxNoStroke.top)
          .subtract(Point(bbox.left, bbox.top))
          .multiply(scale),
      strokeDiff: Point(bbox.width, bbox.height)
          .subtract(Point(bboxNoStroke.width, bboxNoStroke.height))
          .multiply(scale),
    );
  }

  /// This function is an helper for svg import. it returns the center of the object in the svg
  /// untransformed coordinates, by look at the polyline/polygon points.
  /// @private
  /// @return {Point} center point from element coordinates
  @override
  Point $findCenterFromElement() {
    final bbox = makeBoundingBoxFromPoints(points);
    return Point(bbox.left + bbox.width / 2, bbox.top + bbox.height / 2);
  }

  void setDimensions() {
    setBoundingBox();
  }

  void setBoundingBox([bool adjustPosition = false]) {
    final dims = $calcDimensions();
    set({
      'width': dims.width,
      'height': dims.height,
      'pathOffset': dims.pathOffset,
      'strokeOffset': dims.strokeOffset,
      'strokeDiff': dims.strokeDiff,
    });
    if (adjustPosition) {
      setPositionByOrigin(
        Point(dims.left + dims.width / 2, dims.top + dims.height / 2),
        CENTER,
        CENTER,
      );
    }
  }

  /// @deprecated intermidiate method to be removed, do not use
  @override
  bool isStrokeAccountedForInDimensions() {
    return exactBoundingBox;
  }

  /// @override stroke is taken in account in size
  @override
  Point $getNonTransformedDimensions() {
    return exactBoundingBox
        ? // TODO: fix this
        Point(width, height)
        : super.$getNonTransformedDimensions();
  }

  /// @override stroke and skewing are taken into account when projecting stroke on points,
  /// therefore we don't want the default calculation to account for skewing as well.
  /// Though it is possible to pass `width` and `height` in `options`, doing so is very strange, use with discretion.
  ///
  /// @private
  @override
  Point $getTransformedDimensions(
      [Map<String, dynamic> options = const <String, dynamic>{}]) {
    if (exactBoundingBox) {
      Point size;
      /* When `strokeUniform = true`, any changes to the properties require recalculating the `width` and `height` because
        the stroke projections are affected.
        When `strokeUniform = false`, we don't need to recalculate for scale transformations, as the effect of scale on
        projections follows a linear function (e.g. scaleX of 2 just multiply width by 2)*/
      if (options.keys.any(
        (key) => strokeUniform || constructorLayoutProperties.contains(key),
      )) {
        final dims = $calcDimensions(options);
        size = Point(
          toDoubleOrNull(options['width']) ?? dims.width,
          toDoubleOrNull(options['height']) ?? dims.height,
        );
      } else {
        size = Point(
          toDoubleOrNull(options['width']) ?? width,
          toDoubleOrNull(options['height']) ?? height,
        );
      }
      final oScaleX = toDouble(options['scaleX']),
          oScaleY = toDouble(options['scaleY']);
      return size.multiply(
        Point(
          oScaleX != 0 && !oScaleX.isNaN ? oScaleX : scaleX,
          oScaleY != 0 && !oScaleY.isNaN ? oScaleY : scaleY,
        ),
      );
    } else {
      return super.$getTransformedDimensions(options);
    }
  }

  /// Recalculates dimensions when changing skew and scale
  /// @private
  @override
  dynamic $set(String key, Object? value) {
    final changed = _initialized && !_sameValue(getProperty(key), value);
    final output = super.$set(key, value);
    if (exactBoundingBox &&
        changed &&
        (((key == SCALE_X || key == SCALE_Y) &&
                strokeUniform &&
                constructorLayoutProperties.contains('strokeUniform')) ||
            constructorLayoutProperties.contains(key))) {
      setDimensions();
    }
    return output;
  }

  /// Returns object representation of an instance
  /// @param {Array} [propertiesToInclude] Any properties that you might want to additionally include in the output
  /// @return {Object} Object representation of an instance
  @override
  Map<String, dynamic> toObject([List<String> propertiesToInclude = const []]) {
    // PORT NOTE (perf): TS `{...super.toObject(), points}`; the fresh map
    // returned by super is extended in place (same keys and order).
    return super.toObject(propertiesToInclude)
      ..['points'] = [
        for (final p in points) <String, dynamic>{'x': p.x, 'y': p.y}
      ];
  }

  /// Returns svg representation of an instance
  /// @return {Array} an array of strings with the specific svg representation
  /// of the instance
  @override
  List<String> $toSVG([TSVGReviver? reviver]) {
    final diffX = pathOffset.x,
        diffY = pathOffset.y,
        NUM_FRACTION_DIGITS = config.NUM_FRACTION_DIGITS;

    final points = this
        .points
        .map((p) =>
            '${jsNumToString(toFixed(p.x - diffX, NUM_FRACTION_DIGITS))},${jsNumToString(toFixed(p.y - diffY, NUM_FRACTION_DIGITS))}')
        .join(' ');

    return [
      '<${escapeXml(constructorType).toLowerCase()} ',
      'COMMON_PARTS',
      'points="$points" />\n',
    ];
  }

  /// @private
  /// @param {CanvasRenderingContext2D} ctx Context to render on
  @override
  void $render(web.CanvasRenderingContext2D ctx) {
    final len = points.length, x = pathOffset.x, y = pathOffset.y;

    if (len == 0 || points[len - 1].y.isNaN) {
      // do not draw if no points or odd points
      // NaN comes from parseFloat of a empty string in parser
      return;
    }
    ctx.beginPath();
    ctx.moveTo(points[0].x - x, points[0].y - y);
    for (var i = 0; i < len; i++) {
      final point = points[i];
      ctx.lineTo(point.x - x, point.y - y);
    }
    if (!isOpen()) ctx.closePath();
    $renderPaintInOrder(ctx);
  }

  /// Returns complexity of an instance
  /// @return {Number} complexity of this instance
  @override
  int complexity() {
    return points.length;
  }

  /* _FROM_SVG_START_ */

  /// List of attribute names to account for when parsing SVG element (used by {@link Polyline.fromElement})
  /// @see: http://www.w3.org/TR/SVG/shapes.html#PolylineElement
  static List<String> ATTRIBUTE_NAMES = [...SHARED_ATTRIBUTES];

  /// Returns Polyline instance from an SVG element
  /// @param {HTMLElement} element Element to parser
  /// @param {Object} [options] Options object
  static Future<Polyline> fromElement(
    web.Element element, [
    Map<String, dynamic>? options,
    Map<String, dynamic>? cssRules,
  ]) async =>
      polylineFromElement<Polyline>(element, Polyline.ATTRIBUTE_NAMES, options,
          cssRules, (points, o) => Polyline(points, o));

  /* _FROM_SVG_END_ */

  /// Returns Polyline instance from an object representation
  /// @param {Object} object Object to create an instance from
  /// @returns {Promise<Polyline>}
  ///
  /// PORT NOTE: like in TS, [options] is not forwarded to `_fromObject`.
  static Future<Polyline> fromObject(Map<String, dynamic> object,
          [Map<String, dynamic>? options]) =>
      BaseFabricObject.$fromObject<Polyline>(
        object,
        extraParam: 'points',
        createWithExtra: (extra, o) => Polyline(toXYList(extra), o),
      );
}

/// Shared body of `Polyline.fromElement` (TS `new this(...)` is polymorphic;
/// Dart statics are not, so `Polygon.fromElement` reuses it).
T polylineFromElement<T extends Polyline>(
  web.Element element,
  List<String> attributeNames,
  Map<String, dynamic>? options,
  Map<String, dynamic>? cssRules,
  T Function(List<XY> points, Map<String, dynamic> options) create,
) {
  final points = parsePointsAttribute(element.getAttribute('points')),
      // we omit left and top to instruct the constructor to position the object using the bbox
      parsedAttributes =
          parseAttributes(element, attributeNames, _cssRules(cssRules));
  parsedAttributes.remove('left');
  parsedAttributes.remove('top');
  return create(points, {
    ...parsedAttributes,
    ...?options,
  });
}

/// Converts a list of `XY` / `{x, y}` maps (serialized form) to `List<XY>`.
List<XY> toXYList(Object? value) {
  if (value is List<XY>) return value;
  if (value is List) {
    return value.map<XY>((e) {
      if (e is XY) return e;
      if (e is Map) {
        return Point(toDoubleOrNull(e['x']) ?? double.nan,
            toDoubleOrNull(e['y']) ?? double.nan);
      }
      return Point();
    }).toList();
  }
  return <XY>[];
}

Point _toPoint(Object? value) {
  if (value is Point) return value;
  if (value is XY) return Point.fromXY(value);
  if (value is Map) {
    return Point(toDouble(value['x']), toDouble(value['y']));
  }
  return Point();
}

/// JS `a !== b` negated (numbers compared by value, others by identity).
bool _sameValue(Object? a, Object? b) {
  if (a is num && b is num) return a == b;
  if (a is String && b is String) return a == b;
  return identical(a, b);
}

CSSRules? _cssRules(Map<String, dynamic>? rules) {
  if (rules == null || rules is CSSRules) return rules as CSSRules?;
  return rules.map((k, v) => MapEntry(k, Map<String, String>.from(v as Map)));
}
