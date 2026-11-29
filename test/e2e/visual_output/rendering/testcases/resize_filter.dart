// Port of fabric.js
// `packages/e2e/tests/visual-output/rendering/testcases/resize-filter.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/fabric_dart.dart';
import 'package:fabric_dart/filters.dart' as filters;
import 'package:test/test.dart';

import '../../../support/assets.dart';
import '../render_case.dart';

void configureFabric() {
  config.configure({
    'enableGLFiltering': false,
  });
}

final RenderTestType imageResizeTest = RenderTestType(
  title: 'Image resize with canvas zoom',
  golden: 'parrot.png',
  percentage: 0.08,
  size: [200, 200],
  snapshotSuffix: 'resize-filter',
  renderFunction: (canvas) async {
    configureFabric();
    // TS `fabric.Object.ownDefaults` (`Object` = `FabricObject`).
    FabricObject.ownDefaults['objectCaching'] = false;

    final img = await getImage('parrot.png');
    const zoom = 8.0;
    final image = FabricImage(img);
    image.resizeFilter = filters.Resize({'resizeType': 'lanczos'});
    canvas.setZoom(zoom);
    image.scaleToWidth(canvas.width / zoom);
    canvas.add([image]);
    image.setPositionByOrigin(Point(0, 0), 'left', 'top');
    canvas.renderAll();
    return null;
  },
);

final RenderTestType imageResizeTestNoZoom = RenderTestType(
  title: 'Image resize without zoom',
  golden: 'parrot.png',
  percentage: 0.08,
  size: [200, 200],
  snapshotSuffix: 'resize-filter',
  renderFunction: (canvas) async {
    configureFabric();

    final img = await getImage('parrot.png');
    final image = FabricImage(img);
    image.resizeFilter = filters.Resize({'resizeType': 'lanczos'});
    image.scaleToWidth(canvas.width);
    canvas.add([image]);
    image.setPositionByOrigin(Point(0, 0), 'left', 'top');

    canvas.renderAll();
    return null;
  },
);

final RenderTestType imageResizeTestAnamorphic = RenderTestType(
  title: 'Image resize with scaleY != scaleX',
  golden: 'parrotxy.png',
  percentage: 0.08,
  size: [200, 200],
  snapshotSuffix: 'resize-filter',
  renderFunction: (canvas) async {
    configureFabric();

    final img = await getImage('parrot.png');
    final image = FabricImage(img);
    image.resizeFilter = filters.Resize({'resizeType': 'lanczos'});
    image.scaleY = 0.3;
    image.scaleX = 1;
    canvas.add([image]);
    image.setPositionByOrigin(Point(0, 0), 'left', 'top');
    canvas.renderAll();
    return null;
  },
);

final RenderTestType imageResizeTestGroup = RenderTestType(
  title: 'Image resize with scaled group',
  golden: 'parrot.png',
  percentage: 0.08,
  size: [200, 200],
  snapshotSuffix: 'resize-filter',
  renderFunction: (canvas) async {
    configureFabric();

    final img = await getImage('parrot.png');
    final image = FabricImage(img, {'strokeWidth': 0});
    image.resizeFilter = filters.Resize({'resizeType': 'lanczos'});
    final group = Group([image]);
    group.strokeWidth = 0;
    group.scaleToWidth(canvas.width);
    canvas.add([group]);
    group.setPositionByOrigin(Point(0, 0), 'left', 'top');
    canvas.renderAll();
    return null;
  },
);

final RenderTestType blendImageTest2 = RenderTestType(
  title: 'Blend image test with flip',
  golden: 'parrotblend2.png',
  percentage: 0.06,
  size: [400, 400],
  snapshotSuffix: 'resize-filter',
  renderFunction: (canvas) async {
    configureFabric();

    final img = await getImage('parrot.png');
    final image = FabricImage(img);
    final backdropImage = FabricImage(img);
    backdropImage.left = backdropImage.width;
    backdropImage.scaleX = -1;
    image.filters.add(filters.BlendImage({'image': backdropImage}));
    image.applyFilters();
    image.scaleToWidth(400);
    canvas.add([image]);
    image.setPositionByOrigin(Point(0, 0), 'left', 'top');
    canvas.renderAll();
    return null;
  },
);

final RenderTestType blendImageTest = RenderTestType(
  title: 'Blend image test',
  golden: 'parrotblend.png',
  percentage: 0.06,
  size: [400, 400],
  snapshotSuffix: 'resize-filter',
  renderFunction: (canvas) async {
    configureFabric();

    final img = await getImage('parrot.png');
    final backdrop = await getImage('very_large_image.jpg');

    final image = FabricImage(img);
    final backdropImage = FabricImage(backdrop);
    image.filters.add(
      filters.BlendImage({'image': backdropImage, 'alpha': 0.5}),
    );
    image.scaleToWidth(400);
    image.applyFilters();
    canvas.add([image]);
    image.setPositionByOrigin(Point(0, 0), 'left', 'top');
    canvas.renderAll();
    return null;
  },
);

final List<RenderTestType> resizeFilterTests = [
  imageResizeTest,
  imageResizeTestNoZoom,
  imageResizeTestAnamorphic,
  imageResizeTestGroup,
  blendImageTest2,
  blendImageTest,
];
