// Port of fabric.js `packages/e2e/tests/visual-output/rendering/testcases/generic-rendering.ts`.
library;

import 'package:fabric_dart/fabric_dart.dart';

import '../../../support/assets.dart';
import '../render_case.dart';

final generic1 = RenderTestType(
  title: 'Rect with strokeUniform: true',
  golden: 'generic1.png',
  percentage: 0.09,
  size: [150, 60],
  renderFunction: (canvas) async {
    final rect = Rect({
      'width': 20,
      'height': 40,
      'strokeWidth': 2,
      'scaleX': 6,
      'scaleY': 0.5,
      'strokeUniform': true,
      'fill': '',
      'stroke': 'red',
    });
    final rect2 = Rect({
      'width': 60,
      'height': 60,
      'top': 4,
      'left': 4,
      'strokeWidth': 2,
      'scaleX': 2,
      'scaleY': 0.5,
      'strokeUniform': false,
      'fill': '',
      'stroke': 'blue',
    });
    rect.setPositionByOrigin(Point(0, 0), 'left', 'top');
    rect2.setPositionByOrigin(Point(4, 4), 'left', 'top');
    canvas.add([rect]);
    canvas.add([rect2]);
    canvas.renderAll();
    return null;
  },
);

final renderStrokeWithNegativeScale = RenderTestType(
  title: 'Rect with strokeUniform: true and negative scaling',
  golden: 'strokeNegativeScale.png',
  percentage: 0.011,
  disabled: 'node',
  size: [100, 100],
  renderFunction: (canvas) async {
    final rect = Rect({
      'width': 10,
      'height': 10,
      'fill': 'transparent',
      'stroke': 'blue',
      'strokeWidth': 15,
      'strokeUniform': true,
      'strokeDashArray': [2, 2],
    });
    // do not do this at init time or they will be positive
    rect.scaleX = -2;
    rect.scaleY = -4;
    rect.setPositionByOrigin(Point(30, 65), 'left', 'top');

    final rect2 = Rect({
      'width': 10,
      'height': 10,
      'fill': 'transparent',
      'stroke': 'red',
      'strokeWidth': 15,
      'scaleX': -2,
      'scaleY': -4,
      'strokeDashArray': [2, 2],
      'strokeUniform': true,
    });
    rect2.setPositionByOrigin(Point(55, 10), 'left', 'top');

    canvas.add([rect, rect2]);
    canvas.renderAll();
    return null;
  },
);

final shadownonscaling = RenderTestType(
  title: 'Rect DropShadow with nonScaling: true',
  golden: 'shadownonscaling.png',
  percentage: 0.09,
  size: [150, 60],
  renderFunction: (canvas) async {
    final obj = Rect();
    obj.set({
      'width': 10,
      'height': 10,
      'scaleX': 12,
      'scaleY': 3,
      'fill': '#f55',
    });
    obj.set(
      'shadow',
      Shadow({
        'color': 'rgba(0,100,0,0.9)',
        'blur': 5,
        'offsetX': 8,
        'offsetY': 8,
        'nonScaling': true,
      }),
    );
    obj.setPositionByOrigin(Point(5, 10), 'left', 'top');
    canvas.add([obj]);
    canvas.renderAll();
    return null;
  },
);

List<Point> _hexagon() => [
      Point(0, 216),
      Point(125, 433),
      Point(375, 433),
      Point(500, 216),
      Point(375, 0),
      Point(125, 0),
    ];

final polygonWithStroke = RenderTestType(
  title: 'polygon position independently from strokeWidth and origin',
  golden: 'polygonWithStroke.png',
  percentage: 0.09,
  size: [210, 210],
  renderFunction: (canvas) async {
    canvas.set({'backgroundColor': '#AAAA77'});

    final p1 = Polygon(_hexagon(), {'fill': 'white'});
    canvas.add([p1]);

    final p2 = Polygon(_hexagon(), {
      'fill': 'transparent',
      'stroke': '#00AAFFAA',
      'strokeWidth': 15,
      'originX': 'center',
      'originY': 'center',
    });
    canvas.add([p2]);
    canvas.setZoom(0.4);
    canvas.renderAll();
    return null;
  },
);

Gradient _bgGradient(num x2) => Gradient({
      'type': 'linear',
      'gradientTransform': [0.4, -0.4, 0.2, 0.1, 3, 5],
      'coords': {'x1': 0, 'y1': 0, 'x2': x2, 'y2': 0},
      'colorStops': [
        {'offset': 0, 'color': 'green'},
        {'offset': 0.5, 'color': 'white'},
        {'offset': 1, 'color': 'blue'},
      ],
    });

final backgroundWithGradient = RenderTestType(
  title: 'canvas can have a gradient background',
  golden: 'backgroundWithGradient.png',
  percentage: 0.09,
  size: [300, 300],
  renderFunction: (canvas) async {
    final g = _bgGradient(200);
    canvas.set({'backgroundColor': g});
    canvas.renderAll();
    return null;
  },
);

final backgroundWithGradientZoom = RenderTestType(
  title: 'canvas can have a gradient background and being zoomed',
  golden: 'backgroundWithGradientZoom.png',
  percentage: 0.09,
  size: [300, 300],
  renderFunction: (canvas) async {
    canvas.setZoom(0.1);
    final g = _bgGradient(300);
    canvas.set({'backgroundColor': g});
    canvas.renderAll();
    return null;
  },
);

final backgroundWithGradientNoVpt = RenderTestType(
  title: 'canvas can have a gradient background with zoom but being unaffected',
  golden: 'backgroundWithGradient.png',
  percentage: 0.09,
  size: [300, 300],
  renderFunction: (canvas) async {
    canvas.setZoom(0.1);
    canvas.backgroundVpt = false;
    final g = _bgGradient(200);
    canvas.set({'backgroundColor': g});
    canvas.renderAll();
    return null;
  },
);

final objectsInActiveSelections = RenderTestType(
  title: 'objects in activeSelection toCanvasElement',
  golden: 'objectsInActiveSelections.png',
  percentage: 0.09,
  size: [300, 300],
  renderFunction: (canvas) async {
    canvas.setZoom(0.1);
    final rect1 = Rect({
      'fill': 'purple',
      'top': 30,
      'left': 50,
      'width': 30,
      'height': 100,
      'angle': 10,
    });
    final rect2 = Rect({
      'fill': 'green',
      'top': 150,
      'left': 10,
      'width': 300,
      'height': 30,
      'angle': -10,
    });
    ActiveSelection([rect1, rect2]);
    final canvasEl = rect1.toCanvasElement();
    return canvasEl.toDataURL('image/png');
  },
);

final canvasPattern = RenderTestType(
  title: 'canvas with background pattern and export',
  golden: 'canvasPattern.png',
  percentage: 0.09,
  size: [500, 500],
  renderFunction: (canvas) async {
    final img = await getImage('diet.jpeg');
    canvas.backgroundColor = Pattern({
      'source': img,
      'repeat': 'repeat',
      'offsetX': -120,
      'offsetY': 50,
    });
    canvas.renderAll();
    return null;
  },
);

final canvasPatternNearest = RenderTestType(
  title: 'canvas with background pattern and export quality low',
  golden: 'canvasPatternLow.png',
  percentage: 0.09,
  size: [500, 500],
  renderFunction: (canvas) async {
    canvas.patternQuality = 'nearest';
    final img = await getImage('diet.jpeg');
    canvas.backgroundColor = Pattern({
      'source': img,
      'repeat': 'repeat',
      'offsetX': -120,
      'offsetY': 50,
    });
    canvas.renderAll();
    return null;
  },
);

final canvasPatternMultiplier = RenderTestType(
  title: 'canvas with background pattern and multiplier',
  golden: 'canvasPatternMultiplier.png',
  percentage: 0.09,
  size: [500, 500],
  renderFunction: (canvas) async {
    final img = await getImage('diet.jpeg');
    canvas.backgroundColor = Pattern({
      'source': img,
      'repeat': 'repeat',
      'offsetX': -120,
      'offsetY': 50,
    });
    return canvas.toCanvasElement(0.3).toDataURL();
  },
);

final imageSmoothing = RenderTestType(
  title: 'fabric.Image with imageSmoothing false',
  golden: 'imageSoothingOnObject.png',
  percentage: 0.09,
  size: [800, 400],
  renderFunction: (canvas) async {
    final img = await getImage('greyfloral.png');
    final fImg = FabricImage(img, {
      'imageSmoothing': false,
      'scaleX': 10,
      'scaleY': 10,
    });
    final fImg2 = FabricImage(img, {
      'left': 400,
      'scaleX': 10,
      'scaleY': 10,
    });
    canvas.add([fImg]);
    canvas.add([fImg2]);
    canvas.renderAll();
    return null;
  },
);

final toCanvasElementAndControls = RenderTestType(
  title: 'fabric.Canvas will not export controls',
  golden: 'toCanvasElementAndControls.png',
  percentage: 0.02,
  size: [300, 300],
  renderFunction: (canvas) async {
    final rect = Rect({
      'width': 200,
      'height': 200,
      'left': 150.5,
      'top': 150.5,
      'fill': 'yellow',
    });
    canvas.add([rect]);
    canvas.setActiveObject(rect);
    canvas.renderAll();
    return null;
  },
);

final pathWithGradient = RenderTestType(
  title: 'gradient should be applied to path',
  golden: 'pathWithGradient.png',
  percentage: 0.06,
  size: [100, 100],
  renderFunction: (canvas) async {
    final pathWithGradient = Path('M 0 0 L 0 100 L 100 100 L 100 0 Z', {
      'fill': Gradient({
        'gradientUnits': 'percentage',
        'coords': {'x1': 0, 'y1': 0, 'x2': 0, 'y2': 1},
        'colorStops': [
          {'offset': 0, 'color': 'red'},
          {'offset': 1, 'color': 'black'},
        ],
      }),
      'height': 100,
      'width': 100,
    });
    pathWithGradient.setPositionByOrigin(Point(0, 0), 'left', 'top');
    canvas.add([pathWithGradient]);
    canvas.renderAll();
    return null;
  },
);

final gradientStroke = RenderTestType(
  title: 'Use the gradient strokeStyle for line(other shape is ok)',
  golden: 'gradientStroke.png',
  percentage: 0.04,
  size: [300, 300],
  renderFunction: (canvas) async {
    final line = Line([
      10,
      10,
      200,
      200
    ], {
      'stroke': Gradient({
        'type': 'linear',
        'coords': {'x1': 20, 'y1': 0, 'x2': 80, 'y2': 0},
        'colorStops': [
          {'offset': 0, 'color': 'green'},
          {'offset': 0.4, 'color': 'cyan'},
          {'offset': 1, 'color': 'red'},
        ],
        'gradientTransform': [1, 0, 0, 1, 50, 0],
      }),
      'strokeWidth': 20,
    });
    canvas.add([line]);
    canvas.renderAll();
    return null;
  },
);

final textGradientFill = RenderTestType(
  title: 'Use the gradient fillStyle for text',
  golden: 'textGradientFill.png',
  percentage: 0.04,
  size: [300, 100],
  renderFunction: (canvas) async {
    final text = FabricText('Some Text', {
      'fontSize': 40,
      'left': 25,
      'top': -25,
      'fontWeight': 'bold',
      'fill': Gradient({
        'type': 'radial',
        'coords': {'x1': 0, 'y1': 0, 'r1': 100, 'x2': 0, 'y2': 0, 'r2': 50},
        'colorStops': [
          {'offset': 0, 'color': 'white'},
          {'offset': 0.5, 'color': 'indianred'},
          {'offset': 1, 'color': 'green'},
        ],
        'gradientTransform': [1, 0, 0, 1, 50, 50],
      }),
    });
    canvas.add([text]);
    canvas.renderAll();
    return null;
  },
);

final polygonAndPaths = RenderTestType(
  title: 'polygon and paths',
  golden: 'polygonAndPaths.png',
  percentage: 0.04,
  size: [300, 300],
  renderFunction: (canvas) async {
    canvas.backgroundColor = 'yellow';

    for (var i = 0; i < 30; i++) {
      final line = Line([
        i.toDouble(),
        0,
        i.toDouble(),
        30
      ], {
        'strokeWidth': 0.2,
        'stroke': 'lightgrey',
        'objectCaching': false,
      });
      final line2 = Line([
        0,
        i.toDouble(),
        30,
        i.toDouble()
      ], {
        'strokeWidth': 0.2,
        'stroke': 'lightgrey',
        'objectCaching': false,
      });
      canvas.add([line]);
      canvas.add([line2]);
    }

    final points = [Point(2, 2), Point(10, 2), Point(9, 10), Point(4, 10)];

    final polygon = Polygon(points, {
      'strokeWidth': 2,
      'opacity': 0.5,
      'stroke': 'pink',
      'originX': 'right',
      'originY': 'top',
      'fill': '',
      'objectCaching': false,
    });

    final polygon2 = Polygon(points, {
      'strokeWidth': 0.2,
      'stroke': 'black',
      'originX': 'left',
      'originY': 'bottom',
      'fill': '',
      'objectCaching': false,
    });

    const path = 'M 15 2 H 25 L 28 14 25 16 H 17 Z';

    final path1 = Path(path, {
      'strokeWidth': 2,
      'opacity': 0.5,
      'stroke': 'blue',
      'originX': 'right',
      'originY': 'top',
      'fill': '',
      'objectCaching': false,
    });

    final path2 = Path(path, {
      'strokeWidth': 0.2,
      'stroke': 'black',
      'originX': 'left',
      'originY': 'bottom',
      'fill': '',
      'objectCaching': false,
    });

    final line1 = Line([
      6,
      22,
      24,
      22
    ], {
      'strokeWidth': 2,
      'stroke': 'green',
      'originX': 'right',
      'originY': 'top',
      'opacity': 0.5,
      'objectCaching': false,
    });

    final line2 = Line([
      6,
      22,
      24,
      22
    ], {
      'strokeWidth': 0.2,
      'stroke': 'black',
      'objectCaching': false,
      'originX': 'left',
      'originY': 'bottom',
    });

    final line3 = Line([
      6,
      26,
      24,
      26
    ], {
      'strokeWidth': 2,
      'stroke': 'blue',
      'originX': 'right',
      'originY': 'top',
      'opacity': 0.5,
      'strokeLineCap': 'round',
    });

    final line4 = Line([
      6,
      26,
      24,
      26
    ], {
      'strokeWidth': 0.2,
      'stroke': 'black',
      'objectCaching': false,
      'originX': 'left',
      'originY': 'bottom',
    });

    canvas.setZoom(10);
    canvas.add([polygon, polygon2, path1, path2, line1, line2, line3, line4]);
    canvas.renderAll();
    return null;
  },
);

final List<RenderTestType> genericRenderingTests = [
  generic1,
  renderStrokeWithNegativeScale,
  shadownonscaling,
  polygonWithStroke,
  backgroundWithGradient,
  backgroundWithGradientZoom,
  backgroundWithGradientNoVpt,
  objectsInActiveSelections,
  canvasPattern,
  canvasPatternMultiplier,
  canvasPatternNearest,
  imageSmoothing,
  toCanvasElementAndControls,
  pathWithGradient,
  gradientStroke,
  textGradientFill,
  polygonAndPaths,
];
