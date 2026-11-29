// Port of fabric.js `src/shapes/Path.ts`.

import 'package:web/web.dart' as web;

import '../config.dart';
import '../constants.dart';
import '../parser/attributes.dart';
import '../parser/parse_attributes.dart';
import '../parser/typedefs.dart';
import '../point.dart';
import '../typedefs.dart';
import '../util/misc/bounding_box_from_points.dart';
import '../util/misc/to_fixed.dart';
import '../util/path/index.dart';
import '../parser/js_compat.dart';
import 'object/fabric_object.dart';
import 'object/object.dart';

/// TS: `interface IPathBBox extends TBBox { left; top; pathOffset }`
class IPathBBox extends TBBox {
  IPathBBox({
    required super.left,
    required super.top,
    required super.width,
    required super.height,
    required this.pathOffset,
  });

  Point pathOffset;
}

class Path extends FabricObject {
  /// Array of path points
  /// @type Array
  TSimplePathData path = <TSimpleParsedCommand>[];

  Point pathOffset = Point();

  String? sourcePath;

  List<TPathSegmentInfo>? segmentsInfo;

  static const String classType = 'Path';
  @override
  String get constructorType => classType;

  static List<String> cacheProperties = [
    ...FabricObject.cacheProperties,
    'path',
    'fillRule',
  ];
  @override
  List<String> get constructorCacheProperties => Path.cacheProperties;

  /// TS: inherited `FabricObject.getDefaults()` (statics are not inherited in Dart).
  static Map<String, dynamic> getDefaults() => FabricObject.getDefaults();

  /// Constructor
  /// @param {TComplexPathData} path Path data (sequence of coordinates and corresponding "command" tokens)
  /// @param {Partial<PathProps>} [options] Options object
  /// @return {Path} thisArg
  ///
  /// [path] is a `String` (SVG path data) or a `TComplexPathData`
  /// (`List<List<Object>>`, also accepted in its JSON form).
  Path(
    Object? path,
    // todo: evaluate this spread here
    [
    Map<String, dynamic>? options,
  ]) : super() {
    final opts = <String, dynamic>{...?options};
    opts.remove('path');
    final left = opts.remove('left'), top = opts.remove('top');
    // TS: `Object.assign(this, Path.ownDefaults)` (inherited FabricObject defaults).
    assign(FabricObject.ownDefaults);
    setOptions(opts);
    $setPath(
        (path == null || path == '') ? <TComplexParsedCommand>[] : path, true);
    if (left is num) set(LEFT, left.toDouble());
    if (top is num) set(TOP, top.toDouble());
  }

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'path':
        return path;
      case 'pathOffset':
        return pathOffset;
      case 'sourcePath':
        return sourcePath;
      case 'segmentsInfo':
        return segmentsInfo;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'path':
        path = toPathData(value);
        break;
      case 'pathOffset':
        pathOffset = value is Point
            ? value
            : value is XY
                ? Point.fromXY(value)
                : value is Map
                    ? Point(
                        (value['x'] as num?) ?? 0, (value['y'] as num?) ?? 0)
                    : Point();
        break;
      case 'sourcePath':
        sourcePath = value as String?;
        break;
      case 'segmentsInfo':
        segmentsInfo = (value as List?)?.cast<TPathSegmentInfo>();
        break;
      default:
        super.setProperty(key, value);
    }
  }

  /// @private
  /// @param {TComplexPathData | string} path Path data (sequence of coordinates and corresponding "command" tokens)
  /// @param {boolean} [adjustPosition] pass true to reposition the object according to the bounding box
  /// @returns {Point} top left position of the bounding box, useful for complementary positioning
  void $setPath(Object path, [bool adjustPosition = false]) {
    this.path = makePathSimpler(
        path is List ? toPathData(path) : parsePath(path as String));
    setBoundingBox(adjustPosition);
  }

  /// This function is an helper for svg import. it returns the center of the object in the svg
  /// untransformed coordinates, by look at the polyline/polygon points.
  /// @private
  /// @return {Point} center point from element coordinates
  @override
  Point $findCenterFromElement() {
    final bbox = $calcBoundsFromPath();
    return Point(bbox.left + bbox.width / 2, bbox.top + bbox.height / 2);
  }

  /// @private
  /// @param {CanvasRenderingContext2D} ctx context to render path on
  void $renderPathCommands(web.CanvasRenderingContext2D ctx) {
    final l = -pathOffset.x, t = -pathOffset.y;

    ctx.beginPath();

    for (final command in path) {
      switch (command[0] // first letter
          ) {
        case 'L': // lineto, absolute
          ctx.lineTo(_n(command[1]) + l, _n(command[2]) + t);
          break;

        case 'M': // moveTo, absolute
          ctx.moveTo(_n(command[1]) + l, _n(command[2]) + t);
          break;

        case 'C': // bezierCurveTo, absolute
          ctx.bezierCurveTo(
            _n(command[1]) + l,
            _n(command[2]) + t,
            _n(command[3]) + l,
            _n(command[4]) + t,
            _n(command[5]) + l,
            _n(command[6]) + t,
          );
          break;

        case 'Q': // quadraticCurveTo, absolute
          ctx.quadraticCurveTo(
            _n(command[1]) + l,
            _n(command[2]) + t,
            _n(command[3]) + l,
            _n(command[4]) + t,
          );
          break;

        case 'Z':
          ctx.closePath();
          break;
      }
    }
  }

  /// @private
  /// @param {CanvasRenderingContext2D} ctx context to render path on
  @override
  void $render(web.CanvasRenderingContext2D ctx) {
    $renderPathCommands(ctx);
    $renderPaintInOrder(ctx);
  }

  /// Returns string representation of an instance
  /// @return {string} string representation of an instance
  @override
  String toString() {
    return '#<Path (${complexity()}): { "top": ${jsNumToString(top)}, "left": ${jsNumToString(left)} }>';
  }

  /// Returns object representation of an instance
  /// @param {Array} [propertiesToInclude] Any properties that you might want to additionally include in the output
  /// @return {Object} object representation of an instance
  @override
  Map<String, dynamic> toObject([List<String> propertiesToInclude = const []]) {
    // PORT NOTE (perf): TS `{...super.toObject(), path}`; the fresh map
    // returned by super is extended in place (same keys and order).
    return super.toObject(propertiesToInclude)
      ..['path'] = [for (final pathCmd in path) pathCmd.toList()];
  }

  /// Returns dataless object representation of an instance
  /// @param {Array} [propertiesToInclude] Any properties that you might want to additionally include in the output
  /// @return {Object} object representation of an instance
  @override
  Map<String, dynamic> toDatalessObject(
      [List<String> propertiesToInclude = const []]) {
    final o = toObject(propertiesToInclude);
    final sourcePath = this.sourcePath;
    if (sourcePath != null && sourcePath.isNotEmpty) {
      o.remove('path');
      o['sourcePath'] = sourcePath;
    }
    return o;
  }

  /// Returns svg representation of an instance
  /// @return {Array} an array of strings with the specific svg representation
  /// of the instance
  @override
  List<String> $toSVG([TSVGReviver? reviver]) {
    return [
      '<path ',
      'COMMON_PARTS',
      'd="${joinPath(path, config.NUM_FRACTION_DIGITS)}" stroke-linecap="round" />\n',
    ];
  }

  /// @private
  /// @return the path command's translate transform attribute
  String $getOffsetTransform() {
    final digits = config.NUM_FRACTION_DIGITS;
    return ' translate(${jsNumToString(toFixed(-pathOffset.x, digits))}, ${jsNumToString(toFixed(-pathOffset.y, digits))})';
  }

  /// Returns svg clipPath representation of an instance
  /// @param {Function} [reviver] Method for further parsing of svg representation.
  /// @return {string} svg representation of an instance
  @override
  String toClipPathSVG([TSVGReviver? reviver]) {
    final additionalTransform = $getOffsetTransform();
    return '\t${$createBaseClipPathSVGMarkup($toSVG(), reviver: reviver, additionalTransform: additionalTransform)}';
  }

  /// Returns svg representation of an instance
  /// @param {Function} [reviver] Method for further parsing of svg representation.
  /// @return {string} svg representation of an instance
  @override
  String toSVG([TSVGReviver? reviver]) {
    final additionalTransform = $getOffsetTransform();
    return $createBaseSVGMarkup(
      $toSVG(),
      reviver: reviver,
      additionalTransform: additionalTransform,
    );
  }

  /// Returns number representation of an instance complexity
  /// @return {number} complexity of this instance
  @override
  int complexity() {
    return path.length;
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
    });
    // using pathOffset because it match the use case.
    // if pathOffset change here we need to use left + width/2 , top + height/2
    if (adjustPosition) {
      setPositionByOrigin(dims.pathOffset, CENTER, CENTER);
    }
  }

  TBBox $calcBoundsFromPath() {
    final bounds = <XY>[];
    double subpathStartX = 0,
        subpathStartY = 0,
        x = 0, // current x
        y = 0; // current y

    for (final command in path) {
      // current instruction
      switch (command[0] // first letter
          ) {
        case 'L': // lineto, absolute
          x = _n(command[1]);
          y = _n(command[2]);
          bounds.addAll([Point(subpathStartX, subpathStartY), Point(x, y)]);
          break;

        case 'M': // moveTo, absolute
          x = _n(command[1]);
          y = _n(command[2]);
          subpathStartX = x;
          subpathStartY = y;
          break;

        case 'C': // bezierCurveTo, absolute
          bounds.addAll(
            getBoundsOfCurve(
              x,
              y,
              _n(command[1]),
              _n(command[2]),
              _n(command[3]),
              _n(command[4]),
              _n(command[5]),
              _n(command[6]),
            ),
          );
          x = _n(command[5]);
          y = _n(command[6]);
          break;

        case 'Q': // quadraticCurveTo, absolute
          bounds.addAll(
            getBoundsOfCurve(
              x,
              y,
              _n(command[1]),
              _n(command[2]),
              _n(command[1]),
              _n(command[2]),
              _n(command[3]),
              _n(command[4]),
            ),
          );
          x = _n(command[3]);
          y = _n(command[4]);
          break;

        case 'Z':
          x = subpathStartX;
          y = subpathStartY;
          break;
      }
    }
    return makeBoundingBoxFromPoints(bounds);
  }

  /// @private
  IPathBBox $calcDimensions() {
    final bbox = $calcBoundsFromPath();

    return IPathBBox(
      left: bbox.left,
      top: bbox.top,
      width: bbox.width,
      height: bbox.height,
      pathOffset: Point(
        bbox.left + bbox.width / 2,
        bbox.top + bbox.height / 2,
      ),
    );
  }

  /// List of attribute names to account for when parsing SVG element (used by `Path.fromElement`)
  /// @see http://www.w3.org/TR/SVG/paths.html#PathElement
  static List<String> ATTRIBUTE_NAMES = [...SHARED_ATTRIBUTES, 'd'];

  /// Creates an instance of Path from an object
  /// @param {Object} object
  /// @returns {Promise<Path>}
  ///
  /// PORT NOTE: like in TS, [options] is not forwarded to `_fromObject`.
  static Future<Path> fromObject(Map<String, dynamic> object,
          [Map<String, dynamic>? options]) =>
      BaseFabricObject.$fromObject<Path>(
        object,
        extraParam: 'path',
        createWithExtra: (extra, o) => Path(extra, o),
      );

  /// Creates an instance of Path from an SVG <path> element
  /// @param {HTMLElement} element to parse
  /// @param {Partial<PathProps>} [options] Options object
  static Future<Path> fromElement(
    web.Element element, [
    Map<String, dynamic>? options,
    Map<String, dynamic>? cssRules,
  ]) async {
    final parsedAttributes =
        parseAttributes(element, Path.ATTRIBUTE_NAMES, _cssRules(cssRules));
    final d = parsedAttributes.remove('d');
    return Path(d, {
      ...parsedAttributes,
      ...?options,
      // we pass undefined to instruct the constructor to position the object using the bbox
      'left': null,
      'top': null,
    });
  }
}

/// Converts path data (possibly in its JSON form, with `int` numbers and
/// `List<dynamic>` commands) to `List<List<Object>>` where every item after
/// the command letter is a `double`.
TSimplePathData toPathData(Object? value) {
  if (value is! List) return <TSimpleParsedCommand>[];
  return value.map<TSimpleParsedCommand>((cmd) {
    final list = cmd as List;
    // PORT NOTE: serialized paths may carry `null` arguments (e.g.
    // `['z', null]`, that JS ignores); they can't be held by the non-null
    // command list, so they are dropped.
    return <Object>[
      for (var i = 0; i < list.length; i++)
        if (i == 0)
          list[i] as Object
        else if (list[i] != null)
          (list[i] as num).toDouble(),
    ];
  }).toList();
}

double _n(Object value) => (value as num).toDouble();

CSSRules? _cssRules(Map<String, dynamic>? rules) {
  if (rules == null || rules is CSSRules) return rules as CSSRules?;
  return rules.map((k, v) => MapEntry(k, Map<String, String>.from(v as Map)));
}
