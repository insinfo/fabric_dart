// Port of fabric.js
// `packages/e2e/tests/visual-output/rendering/testcases/global-composite-operation.ts`.
@TestOn('browser')
library;

import 'dart:math' as math;

import 'package:fabric_dart/fabric_dart.dart';
import 'package:fabric_dart/util.dart' as util;
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

import '../render_case.dart';

// based on https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/globalCompositeOperation#operations
// source https://github.com/mdn/content/blob/main/files/en-us/web/api/canvas_api/tutorial/compositing/example/index.md

const List<String> OPERATIONS = [
  'color',
  'color-burn',
  'color-dodge',
  'copy',
  'darken',
  'destination-atop',
  'destination-in',
  'destination-out',
  'destination-over',
  'difference',
  'exclusion',
  'hard-light',
  'hue',
  'lighten',
  'lighter',
  'luminosity',
  'multiply',
  'overlay',
  'saturation',
  'screen',
  'soft-light',
  'source-atop',
  'source-in',
  'source-out',
  'source-over',
  'xor',
];

const radius = 100;

const ({int width, int height}) size = (
  width: 320,
  height: 300,
);

/// source https://github.com/mdn/content/blob/main/files/en-us/web/api/canvas_api/tutorial/compositing/example/index.md#utility-functions
web.HTMLCanvasElement colorSphere(int r) {
  final c = util.createCanvasElement();
  c.width = c.height = r * 2;
  final ctx = c.getContext('2d') as web.CanvasRenderingContext2D;
  const rotate = (1 / 360) * math.pi * 2; // per degree
  const oleft = 0;
  const otop = 0;

  for (var n = 0; n < 360; n++) {
    final gradient = ctx.createLinearGradient(
      oleft + r,
      otop,
      oleft + r,
      otop + r,
    );
    gradient.addColorStop(0, 'rgba(0,0,0,0)');
    gradient.addColorStop(0.7, 'hsl(${(n + 300) % 360},100%,50%)');
    gradient.addColorStop(1, 'rgba(255,255,255,1)');
    ctx.beginPath();
    ctx.moveTo(oleft + r, otop);
    ctx.lineTo(oleft + r, otop + r);
    ctx.lineTo(oleft + r + 6, otop);
    ctx.fillStyle = gradient;
    ctx.fill();
    ctx.translate(oleft + r, otop + r);
    ctx.rotate(rotate);
    ctx.translate(-(oleft + r), -(otop + r));
  }

  return c;
}

FabricImage createExisting() {
  final centerPoint = Point(size.width, size.height).scalarDivide(2);
  return FabricImage(colorSphere(radius * 2), {
    'left': centerPoint.x,
    'top': centerPoint.y,
    'originX': 'center',
    'originY': 'center',
  });
}

Group createNew(String operation) {
  final centerPoint = Point(size.width, size.height).scalarDivide(2);

  final circles = [
    (
      fill: 'rgb(255,0,0)',
      center: Point(100, 200),
    ),
    (
      fill: 'rgb(0,0,255)',
      center: Point(220, 200),
    ),
    (
      fill: 'rgb(0,255,0)',
      center: Point(160, 100),
    ),
  ].map((c) {
    return Circle({
      'radius': radius,
      'globalCompositeOperation': 'lighter',
      'fill': c.fill,
      'left': c.center.x,
      'top': c.center.y,
      'originX': 'center',
      'originY': 'center',
    });
  }).toList();

  return Group(circles, {
    'left': centerPoint.x,
    'top': centerPoint.y,
    'originX': 'center',
    'originY': 'center',
    'globalCompositeOperation': operation,
    'objectCaching': true,
  });
}

Group createPreview(String operation) {
  final r1 = Rect({
    'width': 30,
    'height': 30,
    'fill': 'blue',
    'left': 15,
    'top': 15,
  });

  final r2 = Rect({
    'width': 30,
    'height': 30,
    'fill': 'red',
    'globalCompositeOperation': operation,
  });

  return Group([r1, r2], {'objectCaching': true});
}

List<RenderTestType> generateGlobalCompositeTests() {
  return OPERATIONS.map((operation) {
    return RenderTestType(
      title: 'globalCompositeOperation: $operation',
      golden: '$operation.png',
      snapshotSuffix: 'gco',
      percentage: 0.04,
      size: [size.width, size.height],
      renderFunction: (canvas) async {
        // goldens are transparent
        canvas.backgroundColor = 'transparent';

        final bg = createExisting();
        bg.canvas = canvas;
        canvas.backgroundImage = bg;
        canvas.add([
          createPreview(operation),
          createNew(operation),
        ]);
        canvas.renderAll();
        return null;
      },
    );
  }).toList();
}

final List<RenderTestType> globalCompositeOperationTests =
    generateGlobalCompositeTests();
