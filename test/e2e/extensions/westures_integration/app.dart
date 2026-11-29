// Runs in the **BROWSER**. NEW app (NOT a port): `@fabricjs/westures-integration`
// has no e2e test upstream. Exercises lib/src/extensions/westures_integration
// (port of packages/westures-integration/src/index.ts + the Dart port of
// westures 1.1.1) with real multi-touch input, see westures_integration_test.dart.
import 'package:fabric_dart/extensions.dart';
import 'package:fabric_dart/fabric_dart.dart';
import 'package:web/web.dart' as web;

import '../../app/test.dart';

/// Events recorded since the last `takeEvents` (name, target id, extra data).
final List<Map<String, Object?>> _events = [];

String? _idOf(Object? target) {
  if (target == null) return null;
  for (final entry in objectMap.entries) {
    if (identical(entry.value, target)) return entry.key;
  }
  return 'other';
}

void _record(String name, FabricEvent e) {
  _events.add({
    'name': name,
    'target': _idOf(e['target']),
    if (e['scale'] != null) 'scale': e['scale'],
    if (e['rotation'] != null) 'rotation': e['rotation'],
    'eventType': (e['e'] as web.Event?)?.type,
    'pointerType': (e['e'] as web.PointerEvent?)?.pointerType,
  });
}

void setup() {
  beforeAll((canvas) {
    // 200x200 rect covering (200, 100) - (400, 300), center (300, 200)
    final rect = Rect({
      'left': 300,
      'top': 200,
      'originX': 'center',
      'originY': 'center',
      'width': 200,
      'height': 200,
      'fill': 'blue',
      'strokeWidth': 0,
    });
    canvas.add([rect]);
    return {'rect': rect};
  }, {'enableRetinaScaling': false});

  // The gestures are installed on demand (after the VM side enabled touch
  // emulation), so westures' Smoothable sees the emulated touch screen
  // (`matchMedia('(pointer: coarse)')` is read when the gesture is created).
  registerCanvasCommand('addGestures', (canvas, _) {
    addGestures(canvas);
    canvas.on('pinch', (e) => pinchEventHandler(canvas, e));
    canvas.on('rotate', (e) => rotateEventHandler(canvas, e));
    for (final name in [
      'pinch',
      'rotate',
      'mouse:dblclick',
      'mouse:tripleclick',
    ]) {
      canvas.on(name, (e) => _record(name, e));
    }
    final rect = objectMap['rect']!;
    for (final name in ['mousedblclick', 'mousetripleclick']) {
      rect.on(name, (e) => _record('rect:$name', e));
    }
    return {
      'coarse': web.window.matchMedia('(pointer: coarse)').matches,
      'touchAction': canvas.upperCanvasEl.style.touchAction,
    };
  });

  registerCommand('takeEvents', (_) {
    final list = List.of(_events);
    _events.clear();
    return list;
  });

  registerCanvasCommand('activateRect', (canvas, _) {
    canvas.setActiveObject(objectMap['rect']!);
    canvas.renderAll();
    return null;
  });

  registerCanvasCommand('readState', (canvas, _) {
    final rect = objectMap['rect']!;
    return {
      'scaleX': rect.scaleX,
      'scaleY': rect.scaleY,
      'angle': rect.angle,
      'zoom': canvas.getZoom(),
      'active': _idOf(canvas.getActiveObject()),
    };
  });
}
