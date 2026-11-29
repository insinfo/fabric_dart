// Port of fabric.js
// `packages/e2e/tests/visual-output/rendering/testcases/group-layout.ts`.
import 'dart:math' as math;

import 'package:fabric_dart/fabric_dart.dart';
import 'package:fabric_dart/util.dart' as util;

import '../render_case.dart';

Group _createGroupForLayoutTests(String text, Map<String, dynamic> options) {
  final circle = Circle({'radius': 50});
  circle.setPositionByOrigin(Point(100, 50), 'left', 'top');

  final itext = FabricText(text);
  itext.setPositionByOrigin(Point(100, 150), 'left', 'top');

  final rect = Rect({
    'width': 50,
    'height': 50,
    'fill': 'red',
    'opacity': 0.3,
  });
  rect.setPositionByOrigin(Point(0, 200), 'left', 'top');

  return Group([rect, circle, itext], options);
}

List<FabricObject> _createObjectsForOriginTests(
  String originX,
  String originY,
  Map<String, dynamic> options,
) {
  final rect1 = Rect({'width': 30, 'height': 10, 'strokeWidth': 0});
  rect1.setPositionByOrigin(Point(150, 100), 'left', 'top');

  final rect2 = Rect({
    'left': 200,
    'top': 120,
    'width': 10,
    'height': 40,
    'strokeWidth': 0,
  });
  rect2.setPositionByOrigin(Point(200, 120), 'left', 'top');

  final controlPoint = Circle({
    'radius': 5,
    'fill': 'blue',
    'left': 150,
    'top': 100,
    'originX': 'center',
    'originY': 'center',
  });

  final tlControlPoint = Circle({
    'radius': 5,
    'fill': 'red',
    'strokeWidth': 0,
  });
  tlControlPoint.setPositionByOrigin(Point(150, 100), 'left', 'top');

  final g = Group([
    rect1,
    rect2,
    tlControlPoint,
  ], {
    ...options,
    'left': 150,
    'top': 100,
    'originX': originX,
    'originY': originY,
    'backgroundColor': 'pink',
  });

  return [g, controlPoint];
}

final _fitContentLayout = RenderTestType(
  title: 'fit-content layout',
  golden: 'fit-content.png',
  percentage: 0.06,
  size: [400, 300],
  renderFunction: (canvas) async {
    final g = _createGroupForLayoutTests('fit-content layout', {
      'backgroundColor': 'blue',
    });
    canvas.add([g]);
    canvas.renderAll();
    return null;
  },
);

final _fitContentLayoutRelative = RenderTestType(
  title: 'fit-content layout relative',
  golden: 'fit-content.png',
  percentage: 0.06,
  size: [400, 300],
  renderFunction: (canvas) async {
    final g = _createGroupForLayoutTests('fit-content layout relative', {
      'backgroundColor': 'blue',
    });
    final clone = await g.clone() as FabricObject;
    canvas.add([clone]);
    canvas.renderAll();
    return null;
  },
);

final _fitContentReLayout = RenderTestType(
  title: 'fit-content relayout',
  golden: 'fit-content.png',
  percentage: 0.06,
  size: [400, 300],
  renderFunction: (canvas) async {
    final g = _createGroupForLayoutTests('fit-content layout', {
      'backgroundColor': 'blue',
    });
    final objects = g.removeAll();
    // layout
    for (final o in objects) {
      g.add([o]);
    }
    canvas.add([g]);
    canvas.renderAll();
    return null;
  },
);

final _fitContentLayoutWithSkewX = RenderTestType(
  title: 'fit-content layout with skewX',
  golden: 'fit-content-skewX.png',
  percentage: 0.06,
  size: [400 + (300 / math.sqrt2).ceil(), 300],
  renderFunction: (canvas) async {
    final g = _createGroupForLayoutTests('fit-content layout', {
      'backgroundColor': 'blue',
    });
    final pos = g.translateToGivenOrigin(
      Point(g.left, g.top),
      g.originX,
      g.originY,
      'left',
      'top',
    );
    g.skewX = 45;
    g.positionByLeftTop(pos);
    canvas.add([g]);
    canvas.renderAll();
    return null;
  },
);

final _fitContentLayoutWithSkewY = RenderTestType(
  title: 'fit-content layout with skewY',
  golden: 'fit-content-skewY.png',
  percentage: 0.06,
  size: [400, 400 + (400 / math.sqrt2).ceil()],
  renderFunction: (canvas) async {
    final g = _createGroupForLayoutTests('fit-content layout', {
      'backgroundColor': 'blue',
    });
    final pos = g.translateToGivenOrigin(
      Point(g.left, g.top),
      g.originX,
      g.originY,
      'left',
      'top',
    );
    g.skewY = 45;
    g.positionByLeftTop(pos);
    canvas.add([g]);
    canvas.renderAll();
    return null;
  },
);

final _nestedLayout = RenderTestType(
  title: 'unit test scene',
  golden: 'unit-test-scene.png',
  percentage: 0.01,
  size: [120, 210],
  renderFunction: (canvas) async {
    final rect3 = Rect({'width': 100, 'height': 100, 'fill': 'yellow'});
    rect3.setPositionByOrigin(Point(0, 0), 'left', 'top');

    final rect4 = Rect({'width': 100, 'height': 100, 'fill': 'purple'});
    rect4.setPositionByOrigin(Point(100, 100), 'left', 'top');

    final group3 = Group([rect3, rect4], {'scaleX': 0.5, 'scaleY': 0.5});
    group3.subTargetCheck = true;
    group3.setPositionByOrigin(Point(0, 100), 'left', 'top');

    group3.setCoords();

    final rect1 = Rect({'width': 100, 'height': 100, 'fill': 'red'});
    rect1.setPositionByOrigin(Point(0, 0), 'left', 'top');

    final rect2 = Rect({'width': 100, 'height': 100, 'fill': 'blue'});
    rect2.setPositionByOrigin(Point(100, 100), 'left', 'top');

    final g = Group([rect1, rect2, group3], {'top': -150, 'left': -50});
    g.subTargetCheck = true;
    g.setPositionByOrigin(Point(-50, -150), 'left', 'top');

    canvas.viewportTransform = <double>[0.1, 0, 0, 0.1, 100, 200];
    canvas.add([g]);
    canvas.renderAll();
    return null;
  },
);

final _fitContentLayoutChange = RenderTestType(
  title: 'fit-content layout after change',
  golden: 'fit-content2.png',
  percentage: 0.06,
  size: [400, 300],
  renderFunction: (canvas) async {
    final g = _createGroupForLayoutTests('fit-content layout', {
      'backgroundColor': 'blue',
    });

    final point = util.transformPoint(
      Point(50, 0),
      util.invertTransform(g.calcTransformMatrix()),
    );

    final item0 = g.item(0)!;
    item0.setPositionByOrigin(
      Point(point.x, item0.top),
      'left',
      item0.originY,
    );
    final item1 = g.item(1)!;
    final pos = item1.translateToGivenOrigin(
      Point(item1.left, item1.top),
      item1.originX,
      item1.originY,
      'left',
      'top',
    );
    item1.set({'skewX': -45});
    item1.positionByLeftTop(pos);
    g.item(2)!.rotate(45);
    g.triggerLayout(ImperativeLayoutOptions(strategy: FitContentLayout()));
    canvas.add([g]);
    canvas.renderAll();
    return null;
  },
);

final _fitContentLayoutAdd = RenderTestType(
  title: 'fit-content layout add object',
  golden: 'fit-content3.png',
  percentage: 0.06,
  size: [400, 300],
  renderFunction: (canvas) async {
    final g = _createGroupForLayoutTests('fit-content layout', {
      'backgroundColor': 'blue',
      'layoutManager': LayoutManager(),
    });

    final rect = Rect({
      'width': 50,
      'height': 50,
      'fill': 'red',
      'angle': 15,
      'skewY': 30,
    });
    rect.setPositionByOrigin(Point(50, 200), 'left', 'top');
    g.add([rect]);
    canvas.add([g]);
    canvas.renderAll();
    return null;
  },
);

final _clipPathLayout = RenderTestType(
  title: 'clip-path layout',
  golden: 'clip-path.png',
  percentage: 0.06,
  size: [300, 300],
  renderFunction: (canvas) async {
    final g = _createGroupForLayoutTests('clip path layout', {
      'backgroundColor': 'magenta',
      'clipPath': Circle({
        'radius': 110,
        'originX': 'center',
        'originY': 'center',
      }),
      'layoutManager': LayoutManager(ClipPathLayout()),
    });

    canvas.add([g]);
    canvas.renderAll();
    return null;
  },
);

final _clipPathLayoutWithScale = RenderTestType(
  title: 'clip-path layout scaleX value',
  golden: 'clip-path1.png',
  percentage: 0.06,
  size: [300, 300],
  renderFunction: (canvas) async {
    final g = _createGroupForLayoutTests('clip path layout', {
      'backgroundColor': 'magenta',
      'clipPath': Circle({
        'radius': 110,
        'originX': 'center',
        'originY': 'center',
        'scaleX': 0.6,
      }),
      'layoutManager': LayoutManager(ClipPathLayout()),
    });

    canvas.add([g]);
    canvas.renderAll();
    return null;
  },
);

final _clipPathLayout2 = RenderTestType(
  title: 'clip-path layout left, top, originX, originY, scaleX values - WRONG',
  golden: 'clip-path2.png',
  percentage: 0.06,
  size: [330, 330],
  renderFunction: (canvas) async {
    final clipPath = Circle({'radius': 110, 'scaleX': 1.5});
    clipPath.setPositionByOrigin(Point(-150, -100), 'left', 'top');
    final g = _createGroupForLayoutTests('clip path layout', {
      'backgroundColor': 'magenta',
      'clipPath': clipPath,
      'layoutManager': LayoutManager(ClipPathLayout()),
    });

    canvas.add([g]);
    canvas.renderAll();
    return null;
  },
);

final _absClipPathLayout = RenderTestType(
  title: 'absolute clip-path layout',
  golden: 'clip-path3.png',
  percentage: 0.06,
  size: [250, 250],
  renderFunction: (canvas) async {
    final g = _createGroupForLayoutTests('clip path layout', {
      'backgroundColor': '#0dcaf0',
      'clipPath': Circle({
        'radius': 110,
        'originX': 'center',
        'originY': 'center',
        'absolutePositioned': true,
        'left': 50,
        'top': 150,
        'skewX': 20,
      }),
      'layoutManager': LayoutManager(ClipPathLayout()),
    });

    canvas.add([g]);
    canvas.renderAll();
    return null;
  },
);

const _originX = ['left', 'center', 'right'];
const _originY = ['top', 'center', 'bottom'];

List<RenderTestType> _buildOriginTests() {
  final originTests = <RenderTestType>[];

  for (var angle = 0; angle < 360; angle += 30) {
    for (final ox in _originX) {
      for (final oy in _originY) {
        originTests.add(RenderTestType(
          title: 'layout with originX=$ox, originY=$oy and angle=$angle values',
          golden: 'origin-$ox-$oy-${angle}deg.png',
          percentage: 0.001,
          size: [200, 200],
          renderFunction: (canvas) async {
            final objects = _createObjectsForOriginTests(ox, oy, {
              'angle': angle,
            });
            canvas.add(objects);
            canvas.setViewportTransform(<double>[1, 0, 0, 1, -50, 0]);
            canvas.renderAll();
            return null;
          },
        ));
      }
    }
  }

  for (var angle = 0; angle < 360; angle += 30) {
    for (final ox in _originX) {
      for (final oy in _originY) {
        originTests.add(RenderTestType(
          title: 'layout with position and originX=$ox, originY=$oy and '
              'angle=$angle values',
          golden: 'with-position-origin-$ox-$oy-${angle}deg.png',
          percentage: 0.001,
          size: [200, 200],
          renderFunction: (canvas) async {
            final objects = _createObjectsForOriginTests(ox, oy, {
              'angle': angle,
              'left': 150,
              'top': 100,
            });
            canvas.add(objects);
            canvas.setViewportTransform(<double>[1, 0, 0, 1, -50, 0]);
            canvas.renderAll();
            return null;
          },
        ));
      }
    }
  }
  return originTests;
}

final List<RenderTestType> groupLayoutTests = [
  _fitContentLayout,
  _fitContentLayoutRelative,
  _fitContentReLayout,
  _fitContentLayoutWithSkewX,
  _fitContentLayoutWithSkewY,
  _nestedLayout,
  _fitContentLayoutChange,
  _fitContentLayoutAdd,
  _clipPathLayout,
  _clipPathLayoutWithScale,
  _clipPathLayout2,
  _absClipPathLayout,
  ..._buildOriginTests(),
].map((test) => test..snapshotSuffix = 'group-layout').toList();
