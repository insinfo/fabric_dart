// Port of fabric.js `packages/aligning-guidelines/src/util/basic.ts`.

import '../../../point.dart';
import '../../../shapes/object/fabric_object.dart';
import '../typedefs.dart';

/// TS return type of [getDistanceList]: `{ dis, arr }`.
typedef DistanceList = ({double dis, List<Point> arr});

/// TS `point[type]` with `type: 'x' | 'y'`.
double readPointAxis(Point point, String type) =>
    type == 'x' ? point.x : point.y;

double getDistance(num a, num b) {
  return (a - b).abs().toDouble();
}

/// [type] is `'x'` or `'y'`.
DistanceList getDistanceList(Point point, List<Point> list, String type) {
  var dis = double.infinity;
  var arr = <Point>[];
  for (final item in list) {
    final v =
        getDistance(readPointAxis(point, type), readPointAxis(item, type));
    if (dis > v) {
      arr = [];
      dis = v;
    }
    if (dis == v) {
      arr.add(item);
    }
  }
  return (dis: dis, arr: arr);
}

PointMap getPointMap(FabricObject target) {
  final coords = target.getCoords();
  return {
    'tl': coords[0],
    'tr': coords[1],
    'br': coords[2],
    'bl': coords[3],
    'mt': coords[0].add(coords[1]).scalarDivide(2),
    'mr': coords[1].add(coords[2]).scalarDivide(2),
    'mb': coords[2].add(coords[3]).scalarDivide(2),
    'ml': coords[3].add(coords[0]).scalarDivide(2),
  };
}

PointMap getContraryMap(FabricObject target) {
  final aCoords = target.aCoords ?? target.calcACoords();
  return {
    'tl': aCoords.br,
    'tr': aCoords.bl,
    'br': aCoords.tl,
    'bl': aCoords.tr,
    'mt': aCoords.br.add(aCoords.bl).scalarDivide(2),
    'mr': aCoords.bl.add(aCoords.tl).scalarDivide(2),
    'mb': aCoords.tl.add(aCoords.tr).scalarDivide(2),
    'ml': aCoords.tr.add(aCoords.br).scalarDivide(2),
  };
}
