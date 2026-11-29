// Port of fabric.js `packages/aligning-guidelines/src/index.ts`.
//
// PORT NOTES:
// * TS `Object.assign(this, options)` -> the constructor copies the non-null
//   fields of [AligningLineConfig]. The members that TS lets the user replace
//   through the options (`getObjectsByTarget`, `getPointMap`,
//   `getContraryMap`, `getCaCheMapValue`, `drawLine`, `drawX`) are mutable
//   function fields (same names, same call syntax) whose default value is a
//   tear-off of the overridable `default<Name>` method (same pattern used by
//   `Control`). Subclasses override `default<Name>`.
// * The TS `.bind(this)` of the event handlers is not needed: Dart tear-offs
//   of the same instance method are equal, so `canvas.off(name, handler)`
//   removes them.
// * TS `JSON.stringify` / `JSON.parse` of [LineProps] -> `jsonEncode` /
//   `jsonDecode` (see `LineProps.toJson` / `LineProps.fromJson`).

import 'dart:convert';

import '../../canvas/canvas.dart';
import '../../event_type_defs.dart';
import '../../observable.dart';
import '../../point.dart';
import '../../shapes/object/fabric_object.dart';
import '../../util/internals/js_compat.dart' show jsNumToString;
import '../../util/misc/matrix.dart';
import 'typedefs.dart';
import 'util/basic.dart' as basic;
import 'util/collect_line.dart';
import 'util/collect_point.dart';
import 'util/draw.dart' as draw;
import 'util/get_objects_by_target.dart' as objects_by_target;

class AligningGuidelines {
  Canvas canvas;
  Set<String> horizontalLines = <String>{};
  Set<String> verticalLines = <String>{};
  Map<String, List<Point>> cacheMap = <String, List<Point>>{};

  /// When we drag to resize using center points like mt, ml, mb, and mr,
  /// we do not need to draw line segments; we only need to draw the target points.
  bool onlyDrawPoint = false;

  /// Alignment method is required when customizing.
  OriginMap contraryOriginMap = {
    'tl': ['right', 'bottom'],
    'tr': ['left', 'bottom'],
    'br': ['left', 'top'],
    'bl': ['right', 'top'],
    'mt': ['center', 'bottom'],
    'mr': ['left', 'center'],
    'mb': ['center', 'top'],
    'ml': ['right', 'center'],
  };
  double xSize = 2.4;
  List<double>? lineDash;

  /// At what distance from the shape does alignment begin?
  double margin = 4;

  /// Aligning line dimensions
  double width = 1;

  /// Aligning line color
  String color = 'rgba(255,0,0,0.9)';

  /// Close Vertical line, default false.
  bool closeVLine = false;

  /// Close horizontal line, default false.
  bool closeHLine = false;

  /// Returns shapes that can draw aligning lines, default returns all shapes on the canvas excluding groups.
  late Set<FabricObject> Function(FabricObject target) getObjectsByTarget =
      defaultGetObjectsByTarget;

  /// When the user customizes the controller, this property is set to enable or disable automatic alignment through point scaling/resizing.
  late PointMap Function(FabricObject target) getPointMap = defaultGetPointMap;

  /// When the user customizes the controller, this property is used to enable or disable alignment positioning through points.
  late PointMap Function(FabricObject target) getContraryMap =
      defaultGetContraryMap;

  /// Users can customize.
  late List<Point> Function(FabricObject object) getCaCheMapValue =
      defaultGetCaCheMapValue;

  late void Function(Point origin, Point target) drawLine = defaultDrawLine;

  late void Function(Point point, double dir) drawX = defaultDrawX;

  AligningGuidelines(this.canvas, [AligningLineConfig? options]) {
    if (options != null) _assign(options);

    initBehavior();
  }

  /// TS `Object.assign(this, options)`.
  void _assign(AligningLineConfig options) {
    if (options.margin != null) margin = options.margin!;
    if (options.width != null) width = options.width!;
    if (options.color != null) color = options.color!;
    if (options.xSize != null) xSize = options.xSize!;
    if (options.lineDash != null) lineDash = options.lineDash;
    if (options.closeVLine != null) closeVLine = options.closeVLine!;
    if (options.closeHLine != null) closeHLine = options.closeHLine!;
    if (options.getObjectsByTarget != null) {
      getObjectsByTarget = options.getObjectsByTarget!;
    }
    if (options.getPointMap != null) getPointMap = options.getPointMap!;
    if (options.getContraryMap != null) {
      getContraryMap = options.getContraryMap!;
    }
    if (options.contraryOriginMap != null) {
      contraryOriginMap = options.contraryOriginMap!;
    }
    if (options.drawLine != null) drawLine = options.drawLine!;
    if (options.drawX != null) drawX = options.drawX!;
    if (options.getCaCheMapValue != null) {
      getCaCheMapValue = options.getCaCheMapValue!;
    }
  }

  void initBehavior() {
    canvas.on('mouse:up', mouseUp);
    canvas.on('object:resizing', scalingOrResizing);
    canvas.on('object:scaling', scalingOrResizing);
    canvas.on('object:moving', moving);
    canvas.on('before:render', beforeRender);
    canvas.on('after:render', afterRender);
  }

  /// Returns shapes that can draw aligning lines, default returns all shapes on the canvas excluding groups.
  Set<FabricObject> defaultGetObjectsByTarget(FabricObject target) {
    return objects_by_target.getObjectsByTarget(target);
  }

  /// When the user customizes the controller, this property is set to enable or disable automatic alignment through point scaling/resizing.
  PointMap defaultGetPointMap(FabricObject target) {
    return basic.getPointMap(target);
  }

  /// When the user customizes the controller, this property is used to enable or disable alignment positioning through points.
  PointMap defaultGetContraryMap(FabricObject target) {
    return basic.getContraryMap(target);
  }

  /// Users can customize.
  List<Point> defaultGetCaCheMapValue(FabricObject object) {
    // TS `[matrix.toString(), width, height].join()`
    final cacheKey = [
      object.calcTransformMatrix().map(jsNumToString).join(','),
      jsNumToString(object.width),
      jsNumToString(object.height),
    ].join(',');
    final cacheValue = cacheMap[cacheKey];
    if (cacheValue != null) return cacheValue;
    final value = object.getCoords();
    value.add(object.getCenterPoint());
    cacheMap[cacheKey] = value;
    return value;
  }

  void defaultDrawLine(Point origin, Point target) {
    draw.drawLine(this, origin, target);
  }

  void defaultDrawX(Point point, double dir) {
    draw.drawX(this, point, dir);
  }

  void mouseUp([FabricEvent? _]) {
    verticalLines.clear();
    horizontalLines.clear();
    cacheMap.clear();
    canvas.requestRenderAll();
  }

  /// [e] is a TS `BasicTransformEvent & { target: FabricObject }`.
  void scalingOrResizing(FabricEvent e) {
    final target = e.target as FabricObject;
    final transform = e.transform as Transform;
    // We need to obtain the real-time coordinates of the current object, so we need to update them in real-time
    target.setCoords();
    // The value of action can be scaleX, scaleY, scale, resize, etc.
    // If it does not start with "scale," it is considered a modification of size.
    final isScale = (transform.action ?? 'undefined').startsWith('scale');
    verticalLines.clear();
    horizontalLines.clear();

    final objects = getObjectsByTarget(target);
    // When the shape is flipped, the tl obtained through getCoords is actually tr,
    // and tl is actually tr. We need to make correction adjustments.
    // tr <-> tl、 bl <-> br、  mb <-> mt、 ml <-> mr
    var corner = transform.corner;
    if (target.flipX) {
      if (corner.contains('l')) {
        corner = corner.replaceFirst('l', 'r');
      } else if (corner.contains('r')) {
        corner = corner.replaceFirst('r', 'l');
      }
    }
    if (target.flipY) {
      if (corner.contains('t')) {
        corner = corner.replaceFirst('t', 'b');
      } else if (corner.contains('b')) {
        corner = corner.replaceFirst('b', 't');
      }
    }

    // Obtain the coordinates of the current operation point through the value of corner.
    // users can be allowed to customize and pass in custom corners.
    final pointMap = getPointMap(target);
    if (!pointMap.containsKey(corner)) return;
    onlyDrawPoint = corner.contains('m');
    if (onlyDrawPoint) {
      final angle = target.getTotalAngle();
      // When the shape is rotated, it is meaningless to draw points using the center point.
      if (angle.remainder(90) != 0) return;
    }
    // If manipulating tl, then when the shape changes size, it should be positioned by br,
    // and the same applies to others.
    // users can be allowed to customize and pass in custom corners.
    final contraryMap = getContraryMap(target);
    final point = pointMap[corner]!;
    var diagonalPoint = contraryMap[corner]!;
    // When holding the centerKey (default is altKey), the shape will scale based on the center point, with the reference point being the center.
    final isCenter = transform.original.originX == 'center' &&
        transform.original.originY == 'center';
    if (isCenter) {
      final group = target.group;
      final p = group != null
          ? point.transform(invertTransform(group.calcTransformMatrix()))
          : point;
      diagonalPoint = diagonalPoint.add(p).scalarDivide(2);
    }
    final uniformIsToggled =
        readModifierKey(e.e as TPointerEvent?, canvas.uniScaleKey);
    var isUniform = (canvas.uniformScaling && !uniformIsToggled) ||
        (!canvas.uniformScaling && uniformIsToggled);
    // When controlling through the center point,
    // if isUniform is true, it actually changes the skew, so it is meaningless.
    if (onlyDrawPoint) isUniform = false;

    final list = <Point>[];
    for (final object in objects) {
      final d = getCaCheMapValue(object);
      list.addAll(d);
    }

    final props = CollectPointProps(
      target: target,
      point: point,
      diagonalPoint: diagonalPoint,
      corner: corner,
      list: list,
      isScale: isScale,
      isUniform: isUniform,
      isCenter: isCenter,
    );

    // Obtain horizontal and vertical reference lines.
    final noNeedToCollectV =
        onlyDrawPoint && (corner.contains('t') || corner.contains('b'));
    final noNeedToCollectH =
        onlyDrawPoint && (corner.contains('l') || corner.contains('r'));
    final vList =
        noNeedToCollectV ? <LineProps>[] : collectVerticalPoint(this, props);
    final hList =
        noNeedToCollectH ? <LineProps>[] : collectHorizontalPoint(this, props);
    for (final o in vList) {
      // Objects cannot be deduplicated; convert them to strings for deduplication.
      verticalLines.add(jsonEncode(o));
    }
    for (final o in hList) {
      // Objects cannot be deduplicated; convert them to strings for deduplication.
      horizontalLines.add(jsonEncode(o));
    }
  }

  /// [e] is a TS `BasicTransformEvent & { target: FabricObject }`.
  void moving(FabricEvent e) {
    final target = e.target as FabricObject;
    // We need to obtain the real-time coordinates of the current object, so we need to update them in real-time
    target.setCoords();
    onlyDrawPoint = false;
    verticalLines.clear();
    horizontalLines.clear();

    // Find the shapes associated with the current graphic to draw reference lines for it.
    final objects = getObjectsByTarget(target);
    final points = <Point>[];
    // Collect all the points to draw reference lines.
    for (final object in objects) {
      points.addAll(getCaCheMapValue(object));
    }

    // Obtain horizontal and vertical reference lines.
    final lines = collectLine(this, target, points);
    for (final o in lines.vLines) {
      // Objects cannot be deduplicated; convert them to strings for deduplication.
      verticalLines.add(jsonEncode(o));
    }
    for (final o in lines.hLines) {
      // Objects cannot be deduplicated; convert them to strings for deduplication.
      horizontalLines.add(jsonEncode(o));
    }
  }

  void beforeRender([FabricEvent? _]) {
    canvas.clearContext(canvas.contextTop);
  }

  void afterRender([FabricEvent? _]) {
    if (onlyDrawPoint) {
      draw.drawPointList(this);
    } else {
      draw.drawVerticalLine(this);
      draw.drawHorizontalLine(this);
    }
  }

  void dispose() {
    canvas.off('mouse:up', mouseUp);
    canvas.off('object:resizing', scalingOrResizing);
    canvas.off('object:scaling', scalingOrResizing);
    canvas.off('object:moving', moving);
    canvas.off('before:render', beforeRender);
    canvas.off('after:render', afterRender);
  }
}
