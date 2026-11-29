// Port of fabric.js
// `packages/e2e/tests/visual-output/rendering/testcases/filtering.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/fabric_dart.dart';
import 'package:fabric_dart/filters.dart' as filters;
import 'package:test/test.dart';

import '../../../support/assets.dart';
import '../render_case.dart';

List<RenderTestType> imageAlphaBlurFilterTest() {
  return ['enabled', 'disabled'].map((configValue) {
    return RenderTestType(
      title: 'Image blur with transparency webgl $configValue',
      golden: 'blur-with-alpha-webgl-$configValue.png',
      percentage: 0.01,
      size: [1000, 1000],
      snapshotSuffix: 'color-filters',
      renderFunction: (canvas) async {
        config.configure({
          'enableGLFiltering': configValue == 'enabled',
        });
        final img = await getImage('shirt-with-alpha.png');
        final image = FabricImage(img);
        image.filters = [
          filters.Blur({'blur': 0.6}),
        ];
        image.applyFilters();
        image.setPositionByOrigin(Point(0, 0), 'left', 'top');
        canvas.backgroundColor = 'cyan';
        canvas.add([image]);
        canvas.renderAll();
        return null;
      },
    );
  }).toList();
}

List<RenderTestType> imageBlurFilterTest() {
  return ['enabled', 'disabled'].map((configValue) {
    return RenderTestType(
      title: 'Image blur webgl $configValue',
      golden: 'dog_image-webgl-$configValue.png',
      percentage: 0.01,
      size: [1024, 683],
      snapshotSuffix: 'color-filters',
      renderFunction: (canvas) async {
        config.configure({
          'enableGLFiltering': configValue == 'enabled',
        });
        final img = await getImage('dog_image.jpg');
        final image = FabricImage(img);
        image.filters = [
          filters.Blur({'blur': 0.6}),
        ];
        image.applyFilters();
        image.setPositionByOrigin(Point(0, 0), 'left', 'top');
        canvas.backgroundColor = 'cyan';
        canvas.add([image]);
        canvas.renderAll();
        return null;
      },
    );
  }).toList();
}

final List<RenderTestType> colorFilteringTests = [
  ...imageAlphaBlurFilterTest(),
  ...imageBlurFilterTest(),
];
