// Port of the inline cases of fabric.js
// `packages/e2e/tests/visual-output/rendering/renderingCases.ts` (the cases
// spread from `testcases/` are run by their own `<x>_test.dart`).
@TestOn('browser')
library;

import 'package:fabric_dart/fabric_dart.dart';
import 'package:fabric_dart/filters.dart' as filters;
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

import 'render_case.dart';

final List<RenderTestType> renderTests = [
  RenderTestType(
    size: [450, 220],
    percentage: 0.05,
    title: 'polygon boundingbox with skew',
    golden: 'polygonbboxWithSkew.png',
    renderFunction: (canvas) async {
      List<Point> pts() => [
            Point(300, 200),
            Point(440, 340),
            Point(520, 220),
            Point(580, 400),
          ];
      final polygon = Polygon(pts(), {
        'fill': 'blue',
        'skewX': 10,
        'strokeWidth': 2,
        'stroke': 'red',
      });
      canvas.add([polygon]);
      canvas.centerObject(polygon);
      canvas.setActiveObject(polygon);
      return null;
    },
  ),
  RenderTestType(
    size: [450, 220],
    percentage: 0.01,
    title: 'pixelate filter',
    golden: 'pixelate-filter.png',
    renderFunction: (canvas) async {
      final imgSource =
          getFabricDocument().createElement('canvas') as web.HTMLCanvasElement;
      imgSource.width = 450;
      imgSource.height = 220;
      final ctx = imgSource.getContext('2d') as web.CanvasRenderingContext2D;
      final gradient = ctx.createLinearGradient(0, 0, 450, 220);
      gradient.addColorStop(0, 'yellow');
      gradient.addColorStop(0.5, 'black');
      gradient.addColorStop(1, 'cyan');
      ctx.fillStyle = gradient;
      ctx.fillRect(0, 0, imgSource.width, imgSource.height);
      final img = FabricImage(imgSource);
      img.setPositionByOrigin(Point(0, 0), 'left', 'top');
      canvas.add([img]);
      // PORT NOTE: TS `img.filters[0] = ...` on the empty array appends.
      img.filters.add(filters.Pixelate({'blocksize': 20}));
      img.applyFilters();
      return null;
    },
  ),
];

void main() {
  runRenderTests(renderTests);
}
