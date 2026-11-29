// Port of fabric.js
// `packages/e2e/tests/visual-output/rendering/testcases/controls-rendering.ts`.
import 'package:fabric_dart/fabric_dart.dart';

import '../render_case.dart';

final List<RenderTestType> controlsRenderingTests = [
  RenderTestType(
    title: 'Rect with default controls',
    golden: 'controls1.png',
    percentage: 0.02,
    size: [200, 200],
    renderFunction: (canvas) async {
      final rect = Rect({
        'width': 90,
        'height': 90,
        'strokeWidth': 2,
        'fill': 'orange',
        'stroke': 'green',
      });

      canvas.add([rect]);
      rect.setPositionByOrigin(Point(55, 55), 'left', 'top');
      canvas.setActiveObject(rect);
      return null;
    },
  ),
  RenderTestType(
    title: 'Rect with padding',
    golden: 'controls2.png',
    percentage: 0.02,
    size: [200, 200],
    renderFunction: (canvas) async {
      final rect = Rect({
        'width': 90,
        'height': 90,
        'strokeWidth': 2,
        'padding': 8,
        'fill': 'orange',
        'stroke': 'green',
      });

      canvas.add([rect]);
      rect.setPositionByOrigin(Point(55, 55), 'left', 'top');
      canvas.setActiveObject(rect);
      return null;
    },
  ),
  RenderTestType(
    title: 'Rect with padding under group',
    golden: 'controls2.png',
    percentage: 0.02,
    size: [200, 200],
    renderFunction: (canvas) async {
      final rect = Rect({
        'width': 90,
        'height': 90,
        'strokeWidth': 2,
        'padding': 8,
        'fill': 'orange',
        'stroke': 'green',
      });

      final group = Group([rect]);
      group.setPositionByOrigin(Point(55, 55), 'left', 'top');
      group.set({'scaleX': 2});
      rect.set({'scaleX': 0.5});
      canvas.add([group]);
      canvas.setActiveObject(rect);
      return null;
    },
  ),
  RenderTestType(
    title: 'Transparent corner square',
    golden: 'controls3.png',
    percentage: 0.02,
    size: [200, 200],
    renderFunction: (canvas) async {
      final rect = Rect({
        'width': 90,
        'height': 90,
        'strokeWidth': 2,
        'padding': 8,
        'transparentCorners': false,
        'fill': 'orange',
        'stroke': 'green',
      });

      canvas.add([rect]);
      rect.setPositionByOrigin(Point(55, 55), 'left', 'top');
      canvas.setActiveObject(rect);
      return null;
    },
  ),
  RenderTestType(
    title: 'Circle corners green',
    golden: 'controls4.png',
    percentage: 0.02,
    size: [200, 200],
    renderFunction: (canvas) async {
      final rect = Rect({
        'width': 90,
        'height': 90,
        'strokeWidth': 2,
        'padding': 8,
        'cornerStyle': 'circle',
        'cornerColor': 'green',
        'fill': 'orange',
        'stroke': 'green',
      });

      canvas.add([rect]);
      rect.setPositionByOrigin(Point(55, 55), 'left', 'top');
      canvas.setActiveObject(rect);
      return null;
    },
  ),
  RenderTestType(
    title: 'Circle corners solid red',
    golden: 'controls5.png',
    percentage: 0.02,
    size: [200, 200],
    renderFunction: (canvas) async {
      final rect = Rect({
        'width': 90,
        'height': 90,
        'strokeWidth': 2,
        'padding': 8,
        'cornerStyle': 'circle',
        'cornerColor': 'red',
        'transparentCorners': false,
        'fill': 'orange',
        'stroke': 'green',
      });

      canvas.add([rect]);
      rect.setPositionByOrigin(Point(55, 55), 'left', 'top');
      canvas.setActiveObject(rect);
      return null;
    },
  ),
  RenderTestType(
    title: 'Corner size 20 rect style',
    golden: 'controls6.png',
    percentage: 0.02,
    size: [200, 200],
    renderFunction: (canvas) async {
      final rect = Rect({
        'width': 90,
        'height': 90,
        'strokeWidth': 2,
        'padding': 4,
        'cornerSize': 20,
        'cornerColor': 'yellow',
        'transparentCorners': false,
        'fill': 'orange',
        'stroke': 'green',
      });

      canvas.add([rect]);
      rect.setPositionByOrigin(Point(55, 55), 'left', 'top');
      canvas.setActiveObject(rect);
      return null;
    },
  ),
  RenderTestType(
    title: 'Corner size 20 circle style',
    golden: 'controls7.png',
    percentage: 0.02,
    size: [200, 200],
    renderFunction: (canvas) async {
      final rect = Rect({
        'width': 90,
        'height': 90,
        'strokeWidth': 2,
        'padding': 4,
        'cornerStyle': 'circle',
        'cornerSize': 20,
        'cornerColor': 'purple',
        'transparentCorners': false,
        'fill': 'orange',
        'stroke': 'green',
      });

      canvas.add([rect]);
      rect.setPositionByOrigin(Point(55, 55), 'left', 'top');
      canvas.setActiveObject(rect);
      return null;
    },
  ),
  RenderTestType(
    title: 'Control visibility',
    golden: 'controls8.png',
    percentage: 0.02,
    size: [200, 200],
    renderFunction: (canvas) async {
      final rect = Rect({
        'width': 90,
        'height': 90,
        'strokeWidth': 2,
        'padding': 4,
        'cornerSize': 20,
        'cornerColor': 'blue',
        'transparentCorners': false,
        'fill': 'orange',
        'stroke': 'green',
      });

      rect.setControlVisible('tl', false);
      rect.setControlVisible('br', false);

      canvas.add([rect]);
      rect.setPositionByOrigin(Point(55, 55), 'left', 'top');
      canvas.setActiveObject(rect);
      return null;
    },
  ),
  RenderTestType(
    title: 'Control with fill and stroke and dash array',
    golden: 'controls9.png',
    percentage: 0.02,
    size: [200, 200],
    renderFunction: (canvas) async {
      final rect = Rect({
        'width': 90,
        'height': 90,
        'strokeWidth': 2,
        'padding': 4,
        'cornerSize': 17,
        'cornerColor': 'green',
        'cornerStrokeColor': 'pink',
        'transparentCorners': false,
        'cornerDashArray': [3, 3],
        'fill': 'orange',
        'stroke': 'green',
      });

      canvas.add([rect]);
      rect.setPositionByOrigin(Point(55, 55), 'left', 'top');
      canvas.setActiveObject(rect);
      return null;
    },
  ),
  RenderTestType(
    title: 'Control with fill and stroke and dash array with borderScaleFactor',
    golden: 'controls10.png',
    percentage: 0.02,
    size: [200, 200],
    renderFunction: (canvas) async {
      final rect = Rect({
        'width': 90,
        'height': 90,
        'strokeWidth': 2,
        'padding': 4,
        'cornerSize': 15,
        'cornerColor': 'green',
        'cornerStrokeColor': 'pink',
        'transparentCorners': false,
        'cornerDashArray': [3, 3],
        'borderScaleFactor': 3,
        'fill': 'red',
        'stroke': 'blue',
      });

      canvas.add([rect]);
      rect.setPositionByOrigin(Point(55, 55), 'left', 'top');
      canvas.setActiveObject(rect);
      return null;
    },
  ),
  RenderTestType(
    title: 'Controlbox with flipped X',
    golden: 'controls11.png',
    percentage: 0.004,
    size: [150, 170],
    renderFunction: (canvas) async {
      final rect = Rect({
        'width': 90,
        'height': 90,
        'padding': 4,
        'angle': 15,
        'flipX': true,
        'cornerSize': 12,
        'cornerColor': 'green',
        'cornerStrokeColor': 'pink',
        'transparentCorners': true,
        'borderScaleFactor': 3,
        'fill': 'red',
      });

      canvas.add([rect]);
      rect.setPositionByOrigin(Point(35, 35), 'left', 'top');
      canvas.setActiveObject(rect);
      return null;
    },
  ),
  RenderTestType(
    title: 'Controlbox with flipped X in group',
    golden: 'controls11group.png',
    percentage: 0.004,
    size: [150, 180],
    renderFunction: (canvas) async {
      final rect = Rect({
        'width': 90,
        'height': 90,
        'padding': 9,
        'angle': 0,
        'flipX': true,
        'cornerSize': 12,
        'cornerColor': 'green',
        'cornerStrokeColor': 'blue',
        'transparentCorners': false,
        'borderScaleFactor': 3,
        'fill': 'red',
      });

      final group = Group([
        rect
      ], {
        'interactive': true,
        'subTargetCheck': true,
      });

      canvas.add([group]);
      group.setPositionByOrigin(Point(35, 50), 'left', 'top');
      canvas.setActiveObject(rect);
      return null;
    },
  ),
  RenderTestType(
    title: 'Controlbox with flipped Y in rotated group',
    golden: 'controls11group90r.png',
    percentage: 0.004,
    size: [180, 180],
    renderFunction: (canvas) async {
      final rect = Rect({
        'width': 90,
        'height': 90,
        'padding': 9,
        'angle': 0,
        'flipX': false,
        'cornerSize': 12,
        'cornerColor': 'green',
        'cornerStrokeColor': 'blue',
        'transparentCorners': false,
        'borderScaleFactor': 3,
        'fill': 'red',
      });
      rect.setPositionByOrigin(Point(35, 50), 'left', 'top');

      final group = Group([
        rect
      ], {
        'flipY': true,
        'interactive': true,
        'subTargetCheck': true,
      });
      group.setPositionByOrigin(
        Point(110, group.top),
        'right',
        group.originY,
      );
      group.angle = 90;

      canvas.add([group]);
      canvas.setActiveObject(rect);
      return null;
    },
  ),
  RenderTestType(
    title: 'Controlbox opacity single',
    golden: 'controls12.png',
    percentage: 0.004,
    size: [110, 110],
    renderFunction: (canvas) async {
      final rect = Rect({
        'width': 90,
        'height': 90,
        'padding': 3,
        'opacity': 0.4,
        'cornerSize': 12,
        'cornerColor': 'black',
        'cornerStrokeColor': 'black',
        'borderColor': 'black',
        'borderScaleFactor': 4,
        'fill': 'cyan',
        'isMoving': true,
        'borderOpacityWhenMoving': 0.4,
      });
      rect.setPositionByOrigin(Point(10, 10), 'left', 'top');

      canvas.add([rect]);
      canvas.setActiveObject(rect);
      return null;
    },
  ),
  RenderTestType(
    title: 'Controlbox opacity in group',
    golden: 'controls13.png',
    percentage: 0.004,
    size: [110, 110],
    renderFunction: (canvas) async {
      final rect = Rect({
        'width': 90,
        'height': 90,
        'padding': 3,
        'opacity': 0.4,
        'cornerSize': 12,
        'cornerColor': 'black',
        'cornerStrokeColor': 'black',
        'borderColor': 'black',
        'borderScaleFactor': 4,
        'fill': 'cyan',
        'isMoving': true,
        'borderOpacityWhenMoving': 0.4,
      });

      final group = Group([
        rect
      ], {
        'interactive': true,
        'subTargetCheck': true,
      });

      canvas.preserveObjectStacking = false;
      canvas.add([group]);
      group.setPositionByOrigin(Point(10, 10), 'left', 'top');
      canvas.setActiveObject(rect);
      return null;
    },
  ),
  RenderTestType(
    title: 'Controlbox opacity group and as',
    golden: 'controls14.png',
    percentage: 0.004,
    size: [220, 110],
    renderFunction: (canvas) async {
      final rect = Rect({
        'width': 90,
        'height': 90,
        'padding': 3,
        'opacity': 0.4,
        'cornerSize': 12,
        'cornerColor': 'black',
        'cornerStrokeColor': 'black',
        'borderColor': 'black',
        'borderScaleFactor': 4,
        'fill': 'cyan',
        'isMoving': true,
        'borderOpacityWhenMoving': 0.4,
      });

      final rect2 = Rect({
        'width': 90,
        'height': 90,
        'padding': 3,
        'opacity': 0.4,
        'cornerSize': 12,
        'cornerColor': 'black',
        'cornerStrokeColor': 'black',
        'borderColor': 'black',
        'borderScaleFactor': 4,
        'fill': 'lime',
        'isMoving': true,
        'borderOpacityWhenMoving': 0.4,
      });

      final group = Group([
        rect
      ], {
        'interactive': true,
        'subTargetCheck': true,
        'top': 10,
        'left': 10,
      });

      group.setPositionByOrigin(Point(10, 10), 'left', 'top');
      rect2.setPositionByOrigin(Point(120, 10), 'left', 'top');

      canvas.add([group, rect2]);

      final activeSelection = ActiveSelection([
        rect,
        rect2
      ], {
        'canvas': canvas,
        'cornerSize': 12,
        'cornerColor': 'black',
        'cornerStrokeColor': 'black',
        'borderColor': 'black',
        'borderScaleFactor': 4,
      });
      activeSelection.isMoving = true;

      canvas.setActiveObject(activeSelection);
      return null;
    },
  ),
];
