// Port of fabric.js `src/shapes/Triangle.ts`.

import 'package:web/web.dart' as web;

import '../parser/js_compat.dart';
import '../typedefs.dart';
import 'object/fabric_object.dart';
import 'object/object.dart';

final Map<String, dynamic> triangleDefaultValues = <String, dynamic>{
  'width': 100.0,
  'height': 100.0,
};

class Triangle extends FabricObject {
  static const String classType = 'Triangle';
  @override
  String get constructorType => classType;

  static Map<String, dynamic> ownDefaults = triangleDefaultValues;
  @override
  Map<String, dynamic> get constructorOwnDefaults => Triangle.ownDefaults;

  static Map<String, dynamic> getDefaults() => {
        ...FabricObject.getDefaults(),
        ...Triangle.ownDefaults,
      };
  @override
  Map<String, dynamic> constructorGetDefaults() => Triangle.getDefaults();

  /// Constructor
  /// @param {Object} [options] Options object
  Triangle([Map<String, dynamic>? options]) : super() {
    assign(Triangle.ownDefaults);
    setOptions(options);
  }

  /// @private
  /// @param {CanvasRenderingContext2D} ctx Context to render on
  @override
  void $render(web.CanvasRenderingContext2D ctx) {
    final widthBy2 = width / 2, heightBy2 = height / 2;

    ctx.beginPath();
    ctx.moveTo(-widthBy2, heightBy2);
    ctx.lineTo(0, -heightBy2);
    ctx.lineTo(widthBy2, heightBy2);
    ctx.closePath();

    $renderPaintInOrder(ctx);
  }

  /// Returns svg representation of an instance
  /// @return {Array} an array of strings with the specific svg representation
  /// of the instance
  @override
  List<String> $toSVG([TSVGReviver? reviver]) {
    final widthBy2 = width / 2,
        heightBy2 = height / 2,
        points =
            '${jsNumToString(-widthBy2)} ${jsNumToString(heightBy2)},0 ${jsNumToString(-heightBy2)},${jsNumToString(widthBy2)} ${jsNumToString(heightBy2)}';
    return ['<polygon ', 'COMMON_PARTS', 'points="', points, '" />'];
  }

  /// TS inherits `FabricObject.fromObject` (`new this(...)`).
  static Future<Triangle> fromObject(Map<String, dynamic> object,
          [Map<String, dynamic>? options]) =>
      BaseFabricObject.$fromObject<Triangle>(object,
          options: options, create: (o) => Triangle(o));

  /// TS: `classRegistry.setSVGClass(Triangle)` registers the class for the
  /// `triangle` tag, but Triangle declares no `fromElement`, so the inherited
  /// `FabricObject.fromElement` is undefined in TS as well.
  /// PORT NOTE: the Dart registry requires a `FromElementFn`; this mirrors the
  /// fallback of other shapes (parse attributes, construct). It is never
  /// reached by the SVG parser since `triangle` is not an SVG tag.
  static Future<Triangle> fromElement(
    web.Element element, [
    Map<String, dynamic>? options,
    Map<String, dynamic>? cssRules,
  ]) async =>
      Triangle({...?options});
}
