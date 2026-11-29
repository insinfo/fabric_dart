// Port of fabric.js `packages/aligning-guidelines/src/util/collect-point.ts`.
//
// PORT NOTE: the TS functions declared with `this: AligningGuidelines` take
// the instance as explicit first parameter.

import '../../../point.dart';
import '../../../shapes/object/fabric_object.dart';
import '../index.dart';
import '../typedefs.dart';
import 'basic.dart';

/// TS: `CollectPointProps`
class CollectPointProps {
  CollectPointProps({
    required this.target,
    required this.point,
    required this.diagonalPoint,
    required this.list,
    required this.isScale,
    required this.isUniform,
    required this.isCenter,
    required this.corner,
  });

  FabricObject target;

  /// Operation points of the target element: top-left, bottom-left, top-right, bottom-right
  Point point;

  /// Position using diagonal points when resizing/scaling.
  Point diagonalPoint;

  /// Set of points to consider for alignment: [tl, tr, br, bl, center]
  List<Point> list;

  /// Change the zoom or change the size, determine by whether e.transform.action starts with the string "scale"
  bool isScale;

  /// Whether to change uniformly is determined by canvas.uniformScaling and canvas.uniScaleKey.
  bool isUniform;

  /// When holding the centerKey (default is altKey), the shape will scale based on the center point, with the reference point being the center.
  bool isCenter;

  /// tl、tr、br、bl、mt、mr、mb、ml
  String corner;
}

List<LineProps> collectVerticalPoint(
  AligningGuidelines guidelines,
  CollectPointProps props,
) {
  final target = props.target,
      isScale = props.isScale,
      isUniform = props.isUniform,
      corner = props.corner,
      point = props.point,
      diagonalPoint = props.diagonalPoint,
      list = props.list,
      isCenter = props.isCenter;
  final distanceList = getDistanceList(point, list, 'x');
  final dis = distanceList.dis, arr = distanceList.arr;
  final margin = guidelines.margin / guidelines.canvas.getZoom();
  if (dis > margin) return [];
  var v = arr[arr.length - 1].x - point.x;
  // tl bl ml
  // If modifying on the left side, the size decreases; conversely, it increases.
  final dirX = corner.contains('l') ? -1 : 1;
  v *= dirX;

  final width = target.width,
      height = target.height,
      scaleX = target.scaleX,
      scaleY = target.scaleY;
  // Because when modifying through the center point, isUniform is always false, so skew does not need to be considered.
  final dStrokeWidth = target.strokeUniform ? 0 : target.strokeWidth;
  final scaleWidth = scaleX * width + dStrokeWidth;
  final sx = (v + scaleWidth) / scaleWidth;
  // When v equals -scaleWidth, sx equals 0.
  if (sx == 0) return [];
  if (isScale) {
    target.set('scaleX', scaleX * sx);
    if (isUniform) target.set('scaleY', scaleY * sx);
  } else {
    target.set('width', width * sx);
    if (isUniform) target.set('height', height * sx);
  }
  if (isCenter) {
    target.setRelativeXY(diagonalPoint, 'center', 'center');
  } else {
    final originArr = guidelines.contraryOriginMap;
    target.setRelativeXY(
        diagonalPoint, originArr[corner]![0], originArr[corner]![1]);
  }
  target.setCoords();
  return arr.map((target) => LineProps(origin: point, target: target)).toList();
}

List<LineProps> collectHorizontalPoint(
  AligningGuidelines guidelines,
  CollectPointProps props,
) {
  final target = props.target,
      isScale = props.isScale,
      isUniform = props.isUniform,
      corner = props.corner,
      point = props.point,
      diagonalPoint = props.diagonalPoint,
      list = props.list,
      isCenter = props.isCenter;
  final distanceList = getDistanceList(point, list, 'y');
  final dis = distanceList.dis, arr = distanceList.arr;
  final margin = guidelines.margin / guidelines.canvas.getZoom();
  if (dis > margin) return [];
  var v = arr[arr.length - 1].y - point.y;
  // tl mt tr
  // If modifying on the top side, the size decreases; conversely, it increases.
  final dirY = corner.contains('t') ? -1 : 1;
  v *= dirY;

  final width = target.width,
      height = target.height,
      scaleX = target.scaleX,
      scaleY = target.scaleY;
  // Because when modifying through the center point, isUniform is always false, so skew does not need to be considered.
  final dStrokeWidth = target.strokeUniform ? 0 : target.strokeWidth;
  final scaleHeight = scaleY * height + dStrokeWidth;
  final sy = (v + scaleHeight) / scaleHeight;
  // When v equals -scaleHeight, sy equals 0.
  if (sy == 0) return [];
  if (isScale) {
    target.set('scaleY', scaleY * sy);
    if (isUniform) target.set('scaleX', scaleX * sy);
  } else {
    target.set('height', height * sy);
    if (isUniform) target.set('width', width * sy);
  }
  if (isCenter) {
    target.setRelativeXY(diagonalPoint, 'center', 'center');
  } else {
    final originArr = guidelines.contraryOriginMap;
    target.setRelativeXY(
        diagonalPoint, originArr[corner]![0], originArr[corner]![1]);
  }
  target.setCoords();
  return arr.map((target) => LineProps(origin: point, target: target)).toList();
}
