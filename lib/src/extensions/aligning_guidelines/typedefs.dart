// Port of fabric.js `packages/aligning-guidelines/src/typedefs.ts`.

import '../../point.dart';
import '../../shapes/object/fabric_object.dart';

/// TS: `{ origin: Point; target: Point }`
class LineProps {
  LineProps({required this.origin, required this.target});

  Point origin;
  Point target;

  /// TS `JSON.stringify(lineProps)` (a [Point] serializes as `{x, y}`).
  Map<String, dynamic> toJson() => {
        'origin': {'x': origin.x, 'y': origin.y},
        'target': {'x': target.x, 'y': target.y},
      };

  /// TS `JSON.parse(str)` of a serialized [LineProps].
  factory LineProps.fromJson(Map<String, dynamic> json) {
    Point toPoint(Object? p) {
      final m = p as Map;
      return Point(m['x'] as num, m['y'] as num);
    }

    return LineProps(
      origin: toPoint(json['origin']),
      target: toPoint(json['target']),
    );
  }

  @override
  String toString() => 'LineProps(origin: $origin, target: $target)';
}

/// TS: `{ [props: string]: Point }`
typedef PointMap = Map<String, Point>;

/// TS: `{ [props: string]: [TOriginX, TOriginY] }`
///
/// PORT NOTE: the tuple is a 2-items `List<Object>` (`['right', 'bottom']`).
typedef OriginMap = Map<String, List<Object>>;

/// TS: `Partial<AligningLineConfig>` (every field is optional; `null` means
/// "keep the default of [AligningGuidelines]").
///
/// PORT NOTE: TS types `getCaCheMapValue` as `Point[]`, but it is assigned
/// over the method of the same name (`Object.assign(this, options)`), so it is
/// typed here as the method signature.
class AligningLineConfig {
  AligningLineConfig({
    this.margin,
    this.width,
    this.color,
    this.xSize,
    this.lineDash,
    this.closeVLine,
    this.closeHLine,
    this.getObjectsByTarget,
    this.getPointMap,
    this.getContraryMap,
    this.contraryOriginMap,
    this.drawLine,
    this.drawX,
    this.getCaCheMapValue,
  });

  /// At what distance from the shape does alignment begin?
  double? margin;

  /// Aligning line dimensions
  double? width;

  /// Aligning line color
  String? color;

  /// The size of endpoint x, default is 2.4
  double? xSize;

  /// Dashed Line Style
  List<double>? lineDash;

  /// Close Vertical line, default false.
  bool? closeVLine;

  /// Close horizontal line, default false.
  bool? closeHLine;

  /// Returns shapes that can draw aligning lines, default returns all shapes on the canvas excluding groups.
  Set<FabricObject> Function(FabricObject target)? getObjectsByTarget;

  /// When the user customizes the controller, this property is set to enable or disable automatic alignment through point scaling/resizing.
  PointMap Function(FabricObject target)? getPointMap;

  /// When the user customizes the controller, this property is used to enable or disable alignment positioning through points.
  PointMap Function(FabricObject target)? getContraryMap;

  /// Alignment method is required when customizing.
  OriginMap? contraryOriginMap;

  /// Custom Line Drawing
  void Function(Point origin, Point target)? drawLine;

  /// Custom Endpoint Drawing
  void Function(Point point, double dir)? drawX;

  /// When moving a shape, the coordinates of other shapes are calculated only once. You can customize how to cache or clear them
  List<Point> Function(FabricObject object)? getCaCheMapValue;
}
