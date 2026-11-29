// Port of fabric.js
// `packages/e2e/tests/visual-output/rendering/testcases/free-draw.ts`.
@TestOn('browser')
library;

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:fabric_dart/fabric_dart.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

import '../../../support/assets.dart';
import '../render_case.dart';

void setBrush(Canvas canvas, BaseBrush brush) {
  canvas.isDrawingMode = true;
  canvas.freeDrawingBrush = brush;
}

/// TS `{ e: { pointerId: 1 } } as any`: an event with only `pointerId` set
/// (no `isPrimary`, not a touch event), so `_isMainEvent` returns `true`.
final TBrushEventData pointerEventOptions = {
  'e': () {
    final e = web.MouseEvent('mousedown');
    (e as JSObject).setProperty('pointerId'.toJS, 1.toJS);
    return e;
  }(),
};

void pointDrawer(
  List<Point> pointsToDraw,
  BaseBrush brush, [
  bool fireUp = false,
  void Function(Point point, int index, List<Point> points)? onMove,
]) {
  setBrush(brush.canvas, brush);
  brush.onMouseDown(pointsToDraw[0], pointerEventOptions);
  for (var i = 1; i < pointsToDraw.length; i++) {
    // TS re-parses x/y with `parseFloat` (a no-op for numbers).
    brush.onMouseMove(pointsToDraw[i], pointerEventOptions);
    if (onMove != null) {
      onMove(pointsToDraw[i], i, pointsToDraw);
    }
  }
  if (fireUp) {
    brush.onMouseUp(pointerEventOptions);
  }
}

void fireMouseUp(BaseBrush brush) {
  brush.onMouseUp(pointerEventOptions);
}

const Map<String, double> browserShadowBlurConstants = {
  'chrome': 1.5,
  'node': 1,
};

/// These tests always run in the browser.
String getBrowserAgentForConfig() => 'chrome';

void configureFabricForTest() {
  final agent = getBrowserAgentForConfig();
  config.configure({
    'browserShadowBlurConstant':
        browserShadowBlurConstants[agent] ?? browserShadowBlurConstants['node'],
    'enableGLFiltering': false,
  });
  FabricObject.ownDefaults['objectCaching'] = true;
}

final List<Point> freedrawPoints = <List<double>>[
  [24.9, 28.044],
  [23.904, 29.04],
  [23.904, 31.032],
  [25.896, 32.028],
  [27.888, 34.02],
  [29.88, 35.016],
  [32.869, 37.008],
  [35.857, 38.004],
  [38.845, 39.996],
  [41.833, 40.992],
  [45.817, 42.984],
  [49.801, 44.976],
  [52.789, 45.972],
  [57.769, 46.968],
  [60.757, 47.964],
  [62.749, 48.96],
  [66.733, 49.956],
  [68.725, 49.956],
  [71.713, 49.956],
  [73.705, 49.956],
  [75.697, 49.956],
  [77.689, 49.956],
  [79.681, 49.956],
  [81.673, 48.96],
  [82.669, 47.964],
  [83.665, 46.968],
  [84.661, 45.972],
  [85.657, 43.98],
  [85.657, 41.988],
  [84.661, 40.992],
  [83.665, 39.996],
  [81.673, 39.996],
  [79.681, 39.996],
  [77.689, 39.996],
  [75.697, 39.996],
  [73.705, 39.996],
  [72.709, 40.992],
  [72.709, 43.98],
  [72.709, 45.972],
  [72.709, 47.964],
  [72.709, 49.956],
  [72.709, 51.948],
  [72.709, 54.937],
  [73.705, 55.933],
  [74.701, 57.925],
  [76.693, 58.921],
  [77.689, 59.917],
  [79.681, 60.913],
  [81.673, 61.909],
  [83.665, 62.905],
  [85.657, 63.901],
  [87.649, 63.901],
  [90.637, 64.897],
  [92.629, 64.897],
  [94.622, 64.897],
  [96.614, 64.897],
  [98.606, 64.897],
  [100.598, 64.897],
  [102.59, 64.897],
  [105.578, 63.901],
  [106.574, 62.905],
  [108.566, 61.909],
  [109.562, 59.917],
  [110.558, 58.921],
  [111.554, 56.929],
  [113.546, 54.937],
  [113.546, 52.944],
  [114.542, 50.952],
  [115.538, 47.964],
  [115.538, 45.972],
  [115.538, 42.984],
  [115.538, 39.996],
  [115.538, 38.004],
  [114.542, 36.012],
  [113.546, 35.016],
  [112.55, 34.02],
  [111.554, 33.024],
  [109.562, 33.024],
  [107.57, 33.024],
  [107.57, 35.016],
  [107.57, 37.008],
  [108.566, 38.004],
  [109.562, 39.0],
  [110.558, 39.996],
  [112.55, 40.992],
  [115.538, 41.988],
  [118.526, 42.984],
  [121.514, 42.984],
  [123.506, 42.984],
  [125.498, 42.984],
  [128.486, 42.984],
  [130.478, 42.984],
  [132.47, 41.988],
  [133.466, 40.992],
  [134.462, 39.996],
  [135.458, 38.004],
  [135.458, 36.012],
  [135.458, 34.02],
  [135.458, 32.028],
  [134.462, 31.032],
  [133.466, 30.036],
  [132.47, 29.04],
  [131.474, 30.036],
  [130.478, 31.032],
  [130.478, 34.02],
  [129.482, 38.004],
  [129.482, 39.996],
  [128.486, 42.984],
  [128.486, 45.972],
  [128.486, 48.96],
  [128.486, 50.952],
  [128.486, 53.94],
  [128.486, 56.929],
  [128.486, 58.921],
  [128.486, 60.913],
  [128.486, 62.905],
  [128.486, 65.893],
  [129.482, 66.889],
  [129.482, 68.881],
  [131.474, 70.873],
  [131.474, 72.865],
  [132.47, 74.857],
  [134.462, 76.849],
  [134.462, 78.841],
  [135.458, 80.833],
  [136.454, 82.825],
  [137.45, 84.817],
  [138.446, 86.809],
  [138.446, 88.801],
  [137.45, 90.793],
  [134.462, 90.793],
  [132.47, 90.793],
  [129.482, 91.789],
  [127.49, 91.789],
  [124.502, 91.789],
  [120.518, 91.789],
  [117.53, 92.785],
  [114.542, 92.785],
  [110.558, 92.785],
  [106.574, 92.785],
  [102.59, 92.785],
  [99.602, 92.785],
  [95.618, 92.785],
  [91.633, 92.785],
  [88.645, 92.785],
  [84.661, 92.785],
  [82.669, 92.785],
  [79.681, 91.789],
  [77.689, 90.793],
  [74.701, 89.797],
  [72.709, 88.801],
  [70.717, 88.801],
  [67.729, 87.805],
  [66.733, 86.809],
  [64.741, 85.813],
  [61.753, 84.817],
  [59.761, 83.821],
  [57.769, 82.825],
  [55.777, 82.825],
  [53.785, 82.825],
  [51.793, 82.825],
  [48.805, 82.825],
  [46.813, 82.825],
  [43.825, 82.825],
  [41.833, 82.825],
  [39.841, 82.825],
  [37.849, 82.825],
  [35.857, 82.825],
  [34.861, 83.821],
  [33.865, 84.817],
  [32.869, 86.809],
  [32.869, 88.801],
  [31.873, 89.797],
  [31.873, 91.789],
  [31.873, 93.781],
  [30.876, 97.765],
  [30.876, 99.757],
  [30.876, 101.749],
  [30.876, 103.741],
  [30.876, 105.733],
  [30.876, 107.725],
  [30.876, 109.717],
  [30.876, 111.709],
  [31.873, 114.697],
  [32.869, 116.689],
  [34.861, 118.682],
  [35.857, 120.674],
  [37.849, 122.666],
  [39.841, 124.658],
  [41.833, 127.646],
  [42.829, 128.642],
  [44.821, 130.634],
  [46.813, 131.63],
  [48.805, 132.626],
  [50.797, 133.622],
  [52.789, 134.618],
  [54.781, 134.618],
  [56.773, 134.618],
  [58.765, 134.618],
  [59.761, 133.622],
  [61.753, 132.626],
  [63.745, 130.634],
  [64.741, 129.638],
  [65.737, 128.642],
  [66.733, 126.65],
  [68.725, 125.654],
  [69.721, 123.662],
  [71.713, 121.67],
  [72.709, 120.674],
  [73.705, 118.682],
  [74.701, 117.686],
  [76.693, 115.693],
  [77.689, 114.697],
  [78.685, 113.701],
  [80.677, 112.705],
  [82.669, 111.709],
  [84.661, 111.709],
  [86.653, 110.713],
  [88.645, 110.713],
  [90.637, 110.713],
  [93.625, 110.713],
  [97.61, 110.713],
  [100.598, 110.713],
  [102.59, 110.713],
  [105.578, 110.713],
  [108.566, 110.713],
  [110.558, 110.713],
  [113.546, 110.713],
  [116.534, 109.717],
  [120.518, 109.717],
  [122.51, 109.717],
  [124.502, 109.717],
  [126.494, 109.717],
  [127.49, 112.705],
  [127.49, 115.693],
  [128.486, 116.689],
  [128.486, 119.678],
  [128.486, 122.666],
  [128.486, 125.654],
  [128.486, 127.646],
  [127.49, 130.634],
  [126.494, 134.618],
  [124.502, 137.606],
  [122.51, 140.594],
  [121.514, 144.578],
  [118.526, 146.57],
  [116.534, 150.554],
  [114.542, 151.55],
  [111.554, 155.534],
  [109.562, 157.526],
  [107.57, 159.518],
  [105.578, 161.51],
  [103.586, 164.498],
  [101.594, 167.486],
  [100.598, 169.478],
  [99.602, 171.47],
  [98.606, 173.462],
  [96.614, 177.446],
  [96.614, 181.431],
  [95.618, 182.427],
  [95.618, 184.419],
  [95.618, 187.407],
  [95.618, 189.399],
  [95.618, 192.387],
  [96.614, 193.383],
  [97.61, 195.375],
  [98.606, 196.371],
  [99.602, 198.363],
  [100.598, 199.359],
  [101.594, 201.351],
  [102.59, 203.343],
  [102.59, 205.335],
  [102.59, 207.327],
  [102.59, 209.319],
  [99.602, 210.315],
  [97.61, 210.315],
  [95.618, 210.315],
  [93.625, 208.323],
  [91.633, 207.327],
  [89.641, 205.335],
  [88.645, 203.343],
  [86.653, 202.347],
  [85.657, 200.355],
  [82.669, 198.363],
  [81.673, 196.371],
  [77.689, 193.383],
  [76.693, 192.387],
  [74.701, 190.395],
  [71.713, 187.407],
  [68.725, 185.415],
  [66.733, 184.419],
  [64.741, 183.423],
  [62.749, 182.427],
  [61.753, 181.431],
  [59.761, 180.435],
  [57.769, 180.435],
  [56.773, 179.438],
  [56.773, 177.446],
  [56.773, 175.454],
  [55.777, 174.458],
  [55.777, 172.466],
  [54.781, 170.474],
  [54.781, 168.482],
  [53.785, 167.486],
  [52.789, 166.49],
  [51.793, 165.494],
  [49.801, 165.494],
  [47.809, 165.494],
  [45.817, 165.494],
  [42.829, 165.494],
  [40.837, 165.494],
  [38.845, 166.49],
  [36.853, 166.49],
  [35.857, 167.486],
  [34.861, 168.482],
  [33.865, 169.478],
  [32.869, 170.474],
  [31.873, 171.47],
  [31.873, 173.462],
  [31.873, 176.45],
  [31.873, 178.442],
  [31.873, 181.431],
  [32.869, 183.423],
  [33.865, 186.411],
  [34.861, 188.403],
  [34.861, 191.391],
  [35.857, 193.383],
  [35.857, 195.375],
  [35.857, 198.363],
  [35.857, 201.351],
  [35.857, 204.339],
  [35.857, 206.331],
  [35.857, 208.323],
  [34.861, 209.319],
  [33.865, 211.311],
  [32.869, 212.307],
  [31.873, 213.303],
  [30.876, 214.299],
  [32.869, 214.299],
  [33.865, 215.295],
  [35.857, 215.295],
  [38.845, 215.295],
  [41.833, 216.291],
  [44.821, 217.287],
  [47.809, 218.283],
  [51.793, 219.279],
  [55.777, 220.275],
  [56.773, 221.271],
  [59.761, 222.267],
  [62.749, 224.259],
  [64.741, 224.259],
  [65.737, 225.255],
  [66.733, 226.251],
  [68.725, 227.247],
  [69.721, 228.243],
  [71.713, 229.239],
  [73.705, 229.239],
  [74.701, 230.235],
  [77.689, 231.231],
  [79.681, 232.227],
  [83.665, 232.227],
  [85.657, 233.223],
  [88.645, 233.223],
  [91.633, 234.219],
  [94.622, 234.219],
  [97.61, 234.219],
  [100.598, 234.219],
  [104.582, 234.219],
  [107.57, 234.219],
  [111.554, 234.219],
  [114.542, 234.219],
  [117.53, 234.219],
  [122.51, 234.219],
  [126.494, 234.219],
  [129.482, 234.219],
  [131.474, 233.223],
  [133.466, 233.223],
  [135.458, 232.227],
  [138.446, 230.235],
  [140.438, 228.243],
  [142.43, 227.247],
  [144.422, 225.255],
  [145.418, 222.267],
  [148.406, 220.275],
  [149.402, 217.287],
  [150.398, 215.295],
  [152.39, 213.303],
  [153.386, 211.311],
  [154.382, 208.323],
  [155.378, 206.331],
  [156.375, 205.335],
  [157.371, 204.339],
  [158.367, 202.347],
  [159.363, 201.351],
  [158.367, 199.359],
  [157.371, 198.363],
  [155.378, 197.367],
  [153.386, 196.371],
  [151.394, 195.375],
  [148.406, 193.383],
  [144.422, 192.387],
  [143.426, 191.391],
  [141.434, 190.395],
  [139.442, 189.399],
  [137.45, 188.403],
  [135.458, 187.407],
  [134.462, 186.411],
  [133.466, 185.415],
  [131.474, 184.419],
  [130.478, 183.423],
  [129.482, 182.427],
  [128.486, 181.431],
  [128.486, 179.438],
  [128.486, 177.446],
  [128.486, 175.454],
  [129.482, 172.466],
  [130.478, 170.474],
  [131.474, 168.482],
  [133.466, 165.494],
  [135.458, 163.502],
  [137.45, 160.514],
  [138.446, 159.518],
  [140.438, 157.526],
  [141.434, 155.534],
  [143.426, 153.542],
  [144.422, 151.55],
  [145.418, 149.558],
  [147.41, 147.566],
  [147.41, 145.574],
  [148.406, 144.578],
  [149.402, 142.586],
  [150.398, 139.598],
  [150.398, 136.61],
  [150.398, 134.618],
  [150.398, 131.63],
  [150.398, 128.642],
  [150.398, 125.654],
  [150.398, 123.662],
  [150.398, 121.67],
  [150.398, 119.678],
  [150.398, 116.689],
  [149.402, 115.693],
  [149.402, 113.701],
  [149.402, 111.709],
  [150.398, 109.717],
  [151.394, 108.721],
  [153.386, 106.729],
  [154.382, 103.741],
  [157.371, 100.753],
  [158.367, 99.757],
  [159.363, 97.765],
  [161.355, 94.777],
  [163.347, 92.785],
  [164.343, 91.789],
  [165.339, 89.797],
  [166.335, 86.809],
  [167.331, 84.817],
  [167.331, 82.825],
  [167.331, 80.833],
  [167.331, 78.841],
  [167.331, 76.849],
  [167.331, 74.857],
  [166.335, 72.865],
  [165.339, 71.869],
  [164.343, 70.873],
  [163.347, 68.881],
  [162.351, 67.885],
  [161.355, 66.889],
  [160.359, 65.893],
  [159.363, 64.897],
  [158.367, 63.901],
  [157.371, 62.905],
  [156.375, 61.909],
  [155.378, 60.913],
  [154.382, 59.917],
  [153.386, 58.921],
  [152.39, 57.925],
  [152.39, 55.933],
  [152.39, 53.94],
  [152.39, 51.948],
  [153.386, 49.956],
  [154.382, 48.96],
  [154.382, 46.968],
  [155.378, 45.972],
  [156.375, 44.976],
  [156.375, 42.984],
  [157.371, 41.988],
  [158.367, 39.0],
  [159.363, 37.008],
  [159.363, 35.016],
  [160.359, 33.024],
  [161.355, 31.032],
  [161.355, 29.04],
  [162.351, 27.048],
  [162.351, 25.056],
  [163.347, 24.06],
  [164.343, 23.064],
].map((p) => Point(p[0], p[1])).toList();

Future<String?> renderSimpleFreedrawing(Canvas canvas) async {
  configureFabricForTest();
  final brush = PencilBrush(canvas);
  brush.color = 'red';
  brush.width = 2;
  pointDrawer(freedrawPoints, brush);
  return null;
}

Future<String?> renderNoOffset(Canvas canvas) async {
  configureFabricForTest();
  final brush = PencilBrush(canvas);
  brush.color = 'green';
  brush.width = 16;
  pointDrawer(freedrawPoints, brush);
  return null;
}

Future<String?> renderWithShadow(Canvas canvas) async {
  configureFabricForTest();
  final brush = PencilBrush(canvas);
  brush.color = 'blue';
  brush.shadow = Shadow({
    'blur': 10,
    'color': 'red',
  });
  brush.width = 6;
  pointDrawer(freedrawPoints, brush);
  return null;
}

Future<String?> renderWithOpacity(Canvas canvas) async {
  configureFabricForTest();
  final brush = PencilBrush(canvas);
  brush.color = 'rgba(255, 255, 0, 0.4)';
  brush.shadow = Shadow({
    'blur': 10,
    'color': 'green',
  });
  brush.width = 6;
  pointDrawer(freedrawPoints, brush, false);
  return null;
}

Future<String?> renderFreedrawingWithDecimateToPoint(Canvas canvas) async {
  configureFabricForTest();
  final pointsForDot = <List<double>>[
    [14.94, 18.084],
    [14.94, 18.084],
    [14.94, 18.084],
  ].map((p) => Point(p[0], p[1])).toList();
  final brush = PencilBrush(canvas);
  brush.color = 'red';
  brush.width = 15;
  brush.decimate = 1;
  pointDrawer(pointsForDot, brush);
  return null;
}

Future<String?> renderWithDecimation(Canvas canvas) async {
  configureFabricForTest();
  final brush = PencilBrush(canvas);
  brush.color = 'red';
  brush.width = 8;
  pointDrawer(freedrawPoints, brush, true);
  brush.color = 'blue';
  brush.width = 2;
  brush.decimate = 7;
  pointDrawer(freedrawPoints, brush);
  return null;
}

Future<String?> renderPatternBrush(Canvas canvas) async {
  configureFabricForTest();
  final brush = PatternBrush(canvas);
  brush.color = 'red';
  brush.width = 20;
  pointDrawer(freedrawPoints, brush, true);
  brush.color = 'blue';
  brush.width = 15;
  brush.decimate = 7;
  pointDrawer(freedrawPoints, brush);
  return null;
}

Future<String?> renderPatternFromSource(Canvas canvas) async {
  configureFabricForTest();
  final brush = PatternBrush(canvas);
  brush.source = await getImage('greyfloral.png');
  brush.color = 'red';
  brush.width = 25;
  pointDrawer(freedrawPoints, brush, true);
  brush.source = await getImage('parrot.png');
  brush.width = 7;
  pointDrawer(freedrawPoints, brush);
  return null;
}

Future<String?> renderWithText(Canvas canvas) async {
  configureFabricForTest();
  canvas.add([
    IText(
      'This textbox should NOT\nclear the brush during rendering',
    ),
  ]);
  final brush = PencilBrush(canvas);
  brush.color = 'red';
  brush.width = 25;
  pointDrawer(freedrawPoints, brush, false, (point, index, currentPoints) {
    if (index == currentPoints.length - 1) {
      canvas.renderAll();
    }
  });
  return null;
}

final List<RenderTestType> baseTests = [
  RenderTestType(
    title: 'Simple free drawing',
    golden: 'freedrawing1.png',
    percentage: 0.09,
    size: [100, 100],
    renderFunction: renderSimpleFreedrawing,
  ),
  RenderTestType(
    title: 'Simple free drawing, large brush no offset',
    golden: 'freedrawing2.png',
    percentage: 0.09,
    size: [200, 250],
    renderFunction: renderNoOffset,
  ),
  RenderTestType(
    title: 'Simple free drawing, with shadow',
    golden: 'freedrawing3.png',
    percentage: 0.09,
    size: [200, 250],
    renderFunction: renderWithShadow,
  ),
  RenderTestType(
    title: 'Simple free drawing, with opacity',
    golden: 'freedrawing4.png',
    percentage: 0.09,
    size: [200, 250],
    renderFunction: renderWithOpacity,
  ),
  RenderTestType(
    title: 'Simple free drawing to dot',
    golden: 'freedrawing5.png',
    percentage: 0.09,
    size: [50, 50],
    renderFunction: renderFreedrawingWithDecimateToPoint,
  ),
  RenderTestType(
    title: 'Simple free drawing, with high decimation',
    golden: 'freedrawing6.png',
    percentage: 0.09,
    size: [200, 250],
    renderFunction: renderWithDecimation,
  ),
  RenderTestType(
    title: 'Pattern src from `getPatternSrc`',
    golden: 'freedrawingPattern.png',
    percentage: 0.09,
    size: [200, 250],
    renderFunction: renderPatternBrush,
  ),
  RenderTestType(
    title: 'Pattern src from `source`',
    golden: 'freedrawingPatternSource.png',
    percentage: 0.09,
    size: [200, 250],
    renderFunction: renderPatternFromSource,
  ),
  RenderTestType(
    title: 'textbox should not clear brush',
    golden: 'withText.png',
    percentage: 0.02,
    size: [200, 250],
    renderFunction: renderWithText,
  ),
];

List<RenderTestType> createContextTests(
  RenderTestType baseTest,
  List<String> contextTypes,
) {
  return contextTypes.map((contextType) {
    final String golden;
    if (contextType == 'top' || contextType == 'main') {
      golden = '${contextType}_ctx_${baseTest.golden}';
    } else if (contextType == 'mesh') {
      golden = 'mesh_${baseTest.golden}';
    } else if (contextType == 'result') {
      golden = baseTest.golden;
    } else {
      golden = '${contextType}_${baseTest.golden}';
    }

    var disabled = baseTest.disabled;
    if (contextType == 'top' ||
        contextType == 'main' ||
        contextType == 'mesh') {
      disabled = 'node';
    }

    final originalRenderFunction = baseTest.renderFunction;

    // TS `{ ...baseTest }` with `snapshotSuffix`, `title`, `golden`,
    // `disabled` and `renderFunction` overridden.
    return RenderTestType(
      size: baseTest.size,
      percentage: baseTest.percentage,
      title: '${baseTest.title} ($contextType context)',
      golden: golden,
      snapshotSuffix: 'free-draw',
      enableGLFiltering: baseTest.enableGLFiltering,
      only: baseTest.only,
      disabled: disabled,
      renderFunction: (canvas) async {
        await originalRenderFunction(canvas);

        if (contextType == 'top') {
          return canvas.upperCanvasEl.toDataURL();
        } else if (contextType == 'main') {
          canvas.renderAll();
          return canvas.lowerCanvasEl!.toDataURL();
        } else if (contextType == 'mesh') {
          canvas.renderAll();
          canvas.contextContainer!.drawImage(canvas.upperCanvasEl, 0, 0);
          return canvas.lowerCanvasEl!.toDataURL();
        } else if (contextType == 'result') {
          final brush = canvas.freeDrawingBrush;
          if (brush != null) {
            fireMouseUp(brush);
          }
          canvas.renderAll();
          return canvas.lowerCanvasEl!.toDataURL();
        } else {
          return canvas.toDataURL();
        }
      },
    );
  }).toList();
}

const Map<String, List<String>> testConfigurations = {
  'Simple free drawing': ['top', 'mesh', 'result'],
  'Simple free drawing, large brush no offset': ['top', 'mesh', 'result'],
  'Simple free drawing, with shadow': ['top', 'mesh', 'result'],
  'Simple free drawing, with opacity': ['top', 'mesh', 'result'],
  'Simple free drawing to dot': ['top', 'mesh', 'result'],
  'Simple free drawing, with high decimation': [
    'top',
    'main',
    'mesh',
    'result',
  ],
  'Pattern src from `getPatternSrc`': ['top', 'main', 'mesh', 'result'],
  'Pattern src from `source`': ['top', 'main', 'mesh', 'result'],
  'textbox should not clear brush': ['top', 'mesh'],
};

final List<RenderTestType> freedrawTests = [
  for (final baseTest in baseTests)
    ...createContextTests(
        baseTest, testConfigurations[baseTest.title] ?? const ['mesh']),
];
