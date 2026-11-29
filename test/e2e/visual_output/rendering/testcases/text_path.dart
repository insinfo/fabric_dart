// Port of fabric.js
// `packages/e2e/tests/visual-output/rendering/testcases/text-path.ts`.
@TestOn('browser')
library;

import 'dart:js_interop';

import 'package:fabric_dart/fabric_dart.dart';
import 'package:fabric_dart/util.dart' as util;
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

import '../render_case.dart';

final RenderTestType _textpath1 = RenderTestType(
  title: 'text on a circle path',
  golden: 'textpath1.png',
  percentage: 0.09,
  size: [200, 200],
  renderFunction: (canvas) async {
    final circlePath = Path(
      'M 100, 100 m -75, 0 a 75,75 0 1,0 150,0 a 75,75 0 1,0 -150,0',
      {'visible': false},
    );
    final text = FabricText(
      'Hello this is a test of text on a path',
      {
        'path': circlePath,
        'fontSize': 24,
      },
    );
    canvas.add([text]);
    canvas.renderAll();
    return null;
  },
);

final RenderTestType _textpath2 = RenderTestType(
  title: 'text on a triangle with background color',
  golden: 'textpath2.png',
  percentage: 0.09,
  size: [200, 200],
  renderFunction: (canvas) async {
    final tri = Path('M100 5 L 5 195 L 195 195 z', {
      'visible': false,
    });
    final txt = FabricText(
      'wrapping with thigh corners it is what it is. Maybe one day it will look better',
      {
        'fontSize': 16,
        'fontFamily': 'Arial',
        'paintFirst': 'stroke',
        'strokeWidth': 2,
        'strokeLineJoin': 'round',
        'strokeLineCap': 'round',
        'fill': 'blue',
        'stroke': 'red',
        'path': tri,
        'textBackgroundColor': 'yellow',
      },
    );
    txt.setPositionByOrigin(Point(0, 0), 'left', 'top');
    canvas.add([txt]);
    canvas.renderAll();
    return null;
  },
);

final RenderTestType _textpath3 = RenderTestType(
  title: 'Textpath on a particular bezier',
  golden: 'textpath3.png',
  percentage: 0.09,
  size: [610, 270],
  renderFunction: (canvas) async {
    final bez = Path('M -194 -109 C 538 -300 154 50 98 29', {
      'visible': false,
    });
    final txt = FabricText(
      'Testing constant distance on bezier curve.',
      {
        'path': bez,
        'top': 30,
        'left': 30,
      },
    );
    canvas.add([txt]);
    canvas.renderAll();
    return null;
  },
);

final RenderTestType _textpath4 = RenderTestType(
  title: 'textpath aligned right',
  golden: 'textpath4.png',
  percentage: 0.09,
  size: [300, 300],
  renderFunction: (canvas) async {
    final swirl = Path(
      'M 0 0 Q 180 0 180 -101.25 Q 180 -180 90 -180 Q 0 -180 0 -112.5 Q 0 -45 78.75 -45 Q 135 -45 146.25 -90',
      {'visible': false},
    );
    final right = FabricText(
      'Text on a swirl path with textAlign right',
      {
        'left': 50,
        'top': 50,
        'fontSize': 28,
        'textAlign': 'right',
        'charSpacing': 50,
        'path': swirl,
      },
    );
    final centre = FabricText(
      'Text on a swirl path with textAlign center',
      {
        'left': 50,
        'top': 50,
        'fontSize': 28,
        'textAlign': 'center',
        'charSpacing': 50,
        'path': swirl,
      },
    );
    canvas.add([right, centre]);
    canvas.renderAll();
    return null;
  },
);

final RenderTestType _textpath5 = RenderTestType(
  title: 'various textpath aligned',
  golden: 'textpath5.png',
  percentage: 0.016,
  size: [500, 400],
  renderFunction: (canvas) async {
    await canvas.loadFromJSON(
      r'{"version":"7.0.0-beta1","objects":[{"type":"Path","version":"7.0.0-beta1","left":304,"top":254,"width":180,"height":180,"fill":"","stroke":"red","strokeWidth":2,"path":[["M",0,0],["Q",180,0,180,-101.25],["Q",180,-180,90,-180],["Q",0,-180,0,-112.5],["Q",0,-45,78.75,-45],["Q",135,-45,146.25,-90]]},{"type":"Path","version":"7.0.0-beta1","left":291,"top":97,"width":180,"height":180,"fill":"","stroke":"red","strokeWidth":2,"path":[["M",0,0],["Q",180,0,180,-101.25],["Q",180,-180,90,-180],["Q",0,-180,0,-112.5],["Q",0,-45,78.75,-45],["Q",135,-45,146.25,-90]]},{"type":"Path","version":"7.0.0-beta1","left":109,"top":255,"width":180,"height":180,"fill":"","stroke":"red","strokeWidth":2,"path":[["M",0,0],["Q",180,0,180,-101.25],["Q",180,-180,90,-180],["Q",0,-180,0,-112.5],["Q",0,-45,78.75,-45],["Q",135,-45,146.25,-90]]},{"type":"Path","version":"7.0.0-beta1","left":100,"top":105,"width":180,"height":180,"fill":"","stroke":"red","strokeWidth":2,"path":[["M",0,0],["Q",180,0,180,-101.25],["Q",180,-180,90,-180],["Q",0,-180,0,-112.5],["Q",0,-45,78.75,-45],["Q",135,-45,146.25,-90]]},{"fontSize":28,"text":"Text on a swirl textAlign right","charSpacing":50,"textAlign":"right","styles":[],"path":{"type":"Path","version":"7.0.0-beta1","originX":"center","originY":"center","left":90,"top":-90,"width":180,"height":180,"fill":"rgb(0,0,0)","stroke":null,"strokeWidth":1,"strokeDashArray":null,"strokeLineCap":"butt","strokeDashOffset":0,"strokeLineJoin":"miter","strokeUniform":false,"strokeMiterLimit":4,"scaleX":1,"scaleY":1,"angle":0,"flipX":false,"flipY":false,"opacity":1,"shadow":null,"visible":false,"backgroundColor":"","fillRule":"nonzero","paintFirst":"fill","globalCompositeOperation":"source-over","skewX":0,"skewY":0,"path":[["M",0,0],["Q",180,0,180,-101.25],["Q",180,-180,90,-180],["Q",0,-180,0,-112.5],["Q",0,-45,78.75,-45],["Q",135,-45,146.25,-90]]},"type":"Text","version":"7.0.0-beta1","left":100.5,"top":104.5,"width":180,"height":180},{"fontSize":28,"text":"Text on a swirl textAlign left","charSpacing":50,"styles":[],"path":{"type":"Path","version":"7.0.0-beta1","originX":"center","originY":"center","left":90,"top":-90,"width":180,"height":180,"fill":"rgb(0,0,0)","stroke":null,"strokeWidth":1,"strokeDashArray":null,"strokeLineCap":"butt","strokeDashOffset":0,"strokeLineJoin":"miter","strokeUniform":false,"strokeMiterLimit":4,"scaleX":1,"scaleY":1,"angle":0,"flipX":false,"flipY":false,"opacity":1,"shadow":null,"visible":false,"backgroundColor":"","fillRule":"nonzero","paintFirst":"fill","globalCompositeOperation":"source-over","skewX":0,"skewY":0,"path":[["M",0,0],["Q",180,0,180,-101.25],["Q",180,-180,90,-180],["Q",0,-180,0,-112.5],["Q",0,-45,78.75,-45],["Q",135,-45,146.25,-90]]},"type":"Text","version":"7.0.0-beta1","left":105.5,"top":255.5,"width":180,"height":180},{"fontSize":28,"text":"Text on a swirl textAlign center","charSpacing":50,"textAlign":"center","styles":[],"path":{"type":"Path","version":"7.0.0-beta1","originX":"center","originY":"center","left":90,"top":-90,"width":180,"height":180,"fill":"rgb(0,0,0)","stroke":null,"strokeWidth":1,"strokeDashArray":null,"strokeLineCap":"butt","strokeDashOffset":0,"strokeLineJoin":"miter","strokeUniform":false,"strokeMiterLimit":4,"scaleX":1,"scaleY":1,"angle":0,"flipX":false,"flipY":false,"opacity":1,"shadow":null,"visible":false,"backgroundColor":"","fillRule":"nonzero","paintFirst":"fill","globalCompositeOperation":"source-over","skewX":0,"skewY":0,"path":[["M",0,0],["Q",180,0,180,-101.25],["Q",180,-180,90,-180],["Q",0,-180,0,-112.5],["Q",0,-45,78.75,-45],["Q",135,-45,146.25,-90]]},"type":"Text","version":"7.0.0-beta1","left":291.5,"top":99.5,"width":180,"height":180},{"fontSize":28,"text":"full text to understand better a Text on a swirl textAlign","charSpacing":50,"styles":[],"path":{"type":"Path","version":"7.0.0-beta1","originX":"center","originY":"center","left":90,"top":-90,"width":180,"height":180,"fill":"rgb(0,0,0)","stroke":null,"strokeWidth":1,"strokeDashArray":null,"strokeLineCap":"butt","strokeDashOffset":0,"strokeLineJoin":"miter","strokeUniform":false,"strokeMiterLimit":4,"scaleX":1,"scaleY":1,"angle":0,"flipX":false,"flipY":false,"opacity":1,"shadow":null,"visible":false,"backgroundColor":"","fillRule":"nonzero","paintFirst":"fill","globalCompositeOperation":"source-over","skewX":0,"skewY":0,"path":[["M",0,0],["Q",180,0,180,-101.25],["Q",180,-180,90,-180],["Q",0,-180,0,-112.5],["Q",0,-45,78.75,-45],["Q",135,-45,146.25,-90]]},"type":"Text","version":"7.0.0-beta1","left":303.5,"top":254.5,"width":180,"height":180}]}',
    );
    canvas.renderAll();
    return null;
  },
);

final RenderTestType _textpath6 = RenderTestType(
  title: 'textpath with pathSide and pathStartOffset and painted path',
  golden: 'textpath6.png',
  percentage: 0.09,
  size: [300, 200],
  renderFunction: (canvas) async {
    final arc = Path('M 0 0 A 150 350 0 0 1 250 0', {
      'strokeWidth': 2,
      'stroke': 'blue',
      'opacity': 0.5,
      'left': 25,
      'top': 25,
      'fill': 'transparent',
    });
    final txt = FabricText('Text on the right side of a curve', {
      'left': 25,
      'top': 25,
      'fontSize': 28,
      'pathSide': 'right',
      'pathStartOffset': 100,
      'path': arc,
    });
    canvas.add([txt]);
    canvas.renderAll();
    return null;
  },
);

/// #6958: spaces give their tspan a style attribute, which the SVG export
/// used to glue to the rotate attribute, so the whole SVG failed to load.
void _addCurvedTextPath(Canvas canvas) {
  final text = FabricText('TEXT ON A CURVED PATH', {
    'fontSize': 28,
    'fontWeight': 'bold',
    'path': Path('M 0 130 Q 160 -50 320 130', {'visible': false}),
  });
  canvas.add([text]);
  canvas.centerObject(text);
}

final RenderTestType _textpath7 = RenderTestType(
  title: 'textpath with spaces',
  golden: 'textpath7.png',
  percentage: 0.01,
  size: [360, 200],
  // node-canvas draws text on a path too differently for this tolerance
  disabled: 'node',
  renderFunction: (canvas) async {
    _addCurvedTextPath(canvas);
    canvas.renderAll();
    return null;
  },
);

final RenderTestType _textpath7SVG = RenderTestType(
  title: 'textpath with spaces exported to SVG',
  golden: 'textpath7.png',
  percentage: 0.01,
  size: [360, 200],
  disabled: 'node',
  renderFunction: (canvas) async {
    _addCurvedTextPath(canvas);
    final el = util.createCanvasElement();
    el.width = canvas.width.toInt();
    el.height = canvas.height.toInt();
    final ctx = el.getContext('2d') as web.CanvasRenderingContext2D;
    ctx.fillStyle = 'white'.toJS;
    ctx.fillRect(0, 0, el.width, el.height);
    try {
      final image = await util.loadImage(
        'data:image/svg+xml,${Uri.encodeComponent(canvas.toSVG())}',
      );
      ctx.drawImage(image, 0, 0);
    } catch (_) {
      // an invalid SVG doesn't load, leaving the canvas blank
    }
    return el.toDataURL();
  },
);

final List<RenderTestType> textPathTests = [
  _textpath1,
  _textpath2,
  _textpath3,
  _textpath4,
  _textpath5,
  _textpath6,
  _textpath7,
  _textpath7SVG,
];
