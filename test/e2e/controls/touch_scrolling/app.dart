// Runs in the **BROWSER**. Port of tests/controls/touch-scrolling/index.ts
// (setup only: upstream has no index.spec.ts, the page is a manual check)
// plus the commands of the automated check in touch_scrolling_test.dart
// (NOT upstream).
import 'dart:js_interop';

import 'package:fabric_dart/fabric_dart.dart';
import 'package:web/web.dart' as web;

import '../../app/test.dart';

/// index.ts `beforeAll` body, shared with [_recreateCanvas].
Rect _populate(Canvas canvas) {
  final rect = Rect({'width': 50, 'height': 50, 'fill': 'blue'});
  rect.setPositionByOrigin(Point(50, 50), 'left', 'top');
  canvas.setDimensions({'width': 600, 'height': 4000});
  canvas.add([rect]);
  return rect;
}

void setup() {
  beforeAll((canvas) {
    final rect = Rect({'width': 50, 'height': 50, 'fill': 'blue'});
    rect.setPositionByOrigin(Point(50, 50), 'left', 'top');
    canvas.allowTouchScrolling = true;
    canvas.setDimensions({'width': 600, 'height': 4000});
    canvas.add([rect]);
    return {'rect': rect};
  });

  // NOT upstream (automated check): disposes the `#canvas` fabric canvas and
  // creates a new one on a fresh `<canvas id="canvas">` with the index.ts
  // setup. `allowTouchScrolling` is passed to the constructor when `asOption`
  // is true (CanvasDOMManager reads it there to set `touch-action`),
  // otherwise it is assigned after construction, as index.ts does.
  registerCommand('recreateCanvas', _recreateCanvas);

  // NOT upstream: `canvas.getActiveObject()` → 'rect' | 'other' | null.
  registerCanvasCommand('activeObjectId', (canvas, _) {
    final active = canvas.getActiveObject();
    if (active == null) return null;
    return identical(active, objectMap['rect']) ? 'rect' : 'other';
  });
}

Future<Object?> _recreateCanvas(Map<String, dynamic> args) async {
  final allowTouchScrolling = args['allowTouchScrolling'] == true;
  final asOption = args['asOption'] == true;
  final el = web.document.querySelector('#canvas') as web.HTMLCanvasElement;
  final old = canvasFor('#canvas');
  canvasMap.remove(el);
  objectMap.remove('rect');
  await old.dispose();
  final fresh = web.document.createElement('canvas') as web.HTMLCanvasElement
    ..id = 'canvas'
    ..width = 800
    ..height = 600;
  el.replaceWith(fresh);
  final canvas = Canvas(fresh, {
    if (asOption) 'allowTouchScrolling': allowTouchScrolling,
  });
  if (!asOption) canvas.allowTouchScrolling = allowTouchScrolling;
  final rect = _populate(canvas);
  canvasMap[fresh] = canvas;
  objectMap['rect'] = rect;
  web.window.scrollTo(0.toJS, 0);
  return null;
}
