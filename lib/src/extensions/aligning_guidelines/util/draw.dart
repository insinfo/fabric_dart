// Port of fabric.js `packages/aligning-guidelines/src/util/draw.ts`.
//
// PORT NOTE: the TS functions declared with `this: AligningGuidelines` take
// the instance as explicit first parameter.

import 'dart:convert';
import 'dart:js_interop';

import '../../../point.dart';
import '../index.dart';
import '../typedefs.dart';

void drawLine(AligningGuidelines guidelines, Point origin, Point target) {
  final ctx = guidelines.canvas.getTopContext();
  final viewportTransform = guidelines.canvas.viewportTransform;
  final zoom = guidelines.canvas.getZoom();
  ctx.save();
  ctx.transform(
    viewportTransform[0],
    viewportTransform[1],
    viewportTransform[2],
    viewportTransform[3],
    viewportTransform[4],
    viewportTransform[5],
  );
  ctx.lineWidth = guidelines.width / zoom;
  final lineDash = guidelines.lineDash;
  if (lineDash != null) {
    ctx.setLineDash(lineDash.map((e) => e.toJS).toList().toJS);
  }
  ctx.strokeStyle = guidelines.color.toJS;
  ctx.beginPath();
  ctx.moveTo(origin.x, origin.y);
  ctx.lineTo(target.x, target.y);
  ctx.stroke();
  if (lineDash != null) ctx.setLineDash(<JSNumber>[].toJS);

  guidelines.drawX(origin, -1);
  guidelines.drawX(target, 1);
  ctx.restore();
}

void drawX(AligningGuidelines guidelines, Point point, double _) {
  final ctx = guidelines.canvas.getTopContext();
  final zoom = guidelines.canvas.getZoom();
  final size = guidelines.xSize / zoom;
  ctx.save();
  ctx.translate(point.x, point.y);
  ctx.beginPath();
  ctx.moveTo(-size, -size);
  ctx.lineTo(size, size);
  ctx.moveTo(size, -size);
  ctx.lineTo(-size, size);
  ctx.stroke();
  ctx.restore();
}

void _drawPoint(AligningGuidelines guidelines, List<Point> arr) {
  final ctx = guidelines.canvas.getTopContext();
  final viewportTransform = guidelines.canvas.viewportTransform;
  final zoom = guidelines.canvas.getZoom();
  ctx.save();
  ctx.transform(
    viewportTransform[0],
    viewportTransform[1],
    viewportTransform[2],
    viewportTransform[3],
    viewportTransform[4],
    viewportTransform[5],
  );
  ctx.lineWidth = guidelines.width / zoom;
  ctx.strokeStyle = guidelines.color.toJS;
  for (final item in arr) {
    guidelines.drawX(item, 0);
  }
  ctx.restore();
}

LineProps _parse(String v) =>
    LineProps.fromJson(jsonDecode(v) as Map<String, dynamic>);

void drawPointList(AligningGuidelines guidelines) {
  final list = <LineProps>[];
  if (!guidelines.closeVLine) {
    for (final v in guidelines.verticalLines) {
      list.add(_parse(v));
    }
  }
  if (!guidelines.closeHLine) {
    for (final h in guidelines.horizontalLines) {
      list.add(_parse(h));
    }
  }
  final arr = list.map((item) => item.target).toList();
  _drawPoint(guidelines, arr);
}

void drawVerticalLine(AligningGuidelines guidelines) {
  if (guidelines.closeVLine) return;

  for (final v in guidelines.verticalLines) {
    final line = _parse(v);
    final origin = line.origin, target = line.target;
    final o = Point(target.x, origin.y);
    guidelines.drawLine(o, target);
  }
}

void drawHorizontalLine(AligningGuidelines guidelines) {
  if (guidelines.closeHLine) return;

  for (final v in guidelines.horizontalLines) {
    final line = _parse(v);
    final origin = line.origin, target = line.target;
    final o = Point(origin.x, target.y);
    guidelines.drawLine(o, target);
  }
}
