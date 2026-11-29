// Port of fabric.js `packages/aligning-guidelines/src/util/collect-line.ts`.
//
// PORT NOTE: the TS functions declared with `this: AligningGuidelines` take
// the instance as explicit first parameter.

import '../../../point.dart';
import '../../../shapes/object/fabric_object.dart';
import '../index.dart';
import '../typedefs.dart';
import 'basic.dart';

/// TS return type of [collectLine]: `{ vLines, hLines }`.
typedef CollectLineResult = ({List<LineProps> vLines, List<LineProps> hLines});

CollectLineResult collectLine(
  AligningGuidelines guidelines,
  FabricObject target,
  List<Point> points,
) {
  final list = target.getCoords();
  list.add(target.getCenterPoint());
  final margin = guidelines.margin / guidelines.canvas.getZoom();
  final vLines = _collectPoints(
      target: target, list: list, points: points, margin: margin, type: 'x');
  final hLines = _collectPoints(
      target: target, list: list, points: points, margin: margin, type: 'y');

  return (vLines: vLines, hLines: hLines);
}

final List<List<Object>> _originArr = [
  ['left', 'top'],
  ['right', 'top'],
  ['right', 'bottom'],
  ['left', 'bottom'],
  ['center', 'center'],
];

List<LineProps> _collectPoints({
  required FabricObject target,
  required List<Point> list,
  required List<Point> points,
  required double margin,
  required String type,
}) {
  final res = <LineProps>[];
  final arr = <DistanceList>[];
  var min = double.infinity;
  for (final item in list) {
    final o = getDistanceList(item, points, type);
    arr.add(o);
    if (min > o.dis) min = o.dis;
  }
  if (min > margin) return res;
  var b = false;
  for (var i = 0; i < list.length; i++) {
    if (arr[i].dis != min) continue;
    for (final item in arr[i].arr) {
      res.add(LineProps(origin: list[i], target: item));
    }

    if (b) continue;
    b = true;
    final d = readPointAxis(arr[i].arr[0], type) - readPointAxis(list[i], type);
    // It will change the original data, and the next time we collect y, use the modified data.
    for (final item in list) {
      if (type == 'x') {
        item.x += d;
      } else {
        item.y += d;
      }
    }
    target.setXY(list[i], _originArr[i][0], _originArr[i][1]);
    target.setCoords();
  }

  return res;
}
