// Subset of test/support/utils.dart (port of fabric.js test/utils.ts) used by
// the shape/brush tests. PORT NOTE: kept local because test/support/utils.dart
// did not compile (createLayoutEvent) when these tests were written; switch
// back to it once fixed.

import 'dart:js_interop';

import 'package:fabric_dart/src/constants.dart' show VERSION;
import 'package:fabric_dart/src/shapes/rect.dart';
import 'package:web/web.dart' as web;

const String SVG_NS = 'http://www.w3.org/2000/svg';

web.Element createSVGElement(String tag,
    [Map<String, Object> attrs = const {}]) {
  final el = web.document.createElementNS(SVG_NS, tag);
  attrs.forEach((key, value) => el.setAttribute(key, '$value'));
  return el;
}

const Map<String, dynamic> BASE_OBJECT_PROPS = {
  'type': 'Object',
  'originX': 'center',
  'originY': 'center',
  'left': 0,
  'top': 0,
  'width': 0,
  'height': 0,
  'fill': 'rgb(0,0,0)',
  'stroke': null,
  'strokeWidth': 1,
  'strokeDashArray': null,
  'strokeLineCap': 'butt',
  'strokeDashOffset': 0,
  'strokeLineJoin': 'miter',
  'strokeMiterLimit': 4,
  'scaleX': 1,
  'scaleY': 1,
  'angle': 0,
  'flipX': false,
  'flipY': false,
  'opacity': 1,
  'shadow': null,
  'visible': true,
  'backgroundColor': '',
  'fillRule': 'nonzero',
  'paintFirst': 'fill',
  'globalCompositeOperation': 'source-over',
  'skewX': 0,
  'skewY': 0,
  'strokeUniform': false,
};

Map<String, dynamic> createReferenceObject(String type,
        [Map<String, dynamic> shapeProps = const {}]) =>
    <String, dynamic>{
      'version': VERSION,
      ...BASE_OBJECT_PROPS,
      'type': type,
      ...shapeProps,
    };

Rect makeRect([Map<String, dynamic> options = const {}]) =>
    Rect({'width': 10, 'height': 10, ...options});

const List<Map<String, num>> _RECT_FIXTURES = [
  {'top': 105, 'left': 115, 'width': 30, 'height': 10},
  {'top': 140, 'left': 55, 'width': 10, 'height': 40},
  {'top': 60, 'left': 10, 'width': 20, 'height': 40},
  {'top': 95, 'left': 95, 'width': 40, 'height': 40},
];

List<Rect> makeRects(int count, [Map<String, dynamic> options = const {}]) =>
    List.generate(count, (i) {
      final fixture = i < _RECT_FIXTURES.length
          ? _RECT_FIXTURES[i]
          : {
              'top': 50 * (i + 1),
              'left': 50 * (i + 1),
              'width': 20,
              'height': 20
            };
      return Rect({...fixture, ...options});
    });

/// TS `createPointerEvent`: in the browser we build a real `MouseEvent`
/// (the TS version fakes a plain object; `which` is derived from `button`).
web.MouseEvent createPointerEvent({
  num clientX = 0,
  num clientY = 0,
  int button = 0,
  bool shiftKey = false,
  bool ctrlKey = false,
  bool altKey = false,
  bool metaKey = false,
  String type = 'mousedown',
  web.EventTarget? target,
}) {
  final event = web.MouseEvent(
    type,
    web.MouseEventInit(
      clientX: clientX.toInt(),
      clientY: clientY.toInt(),
      button: button,
      shiftKey: shiftKey,
      ctrlKey: ctrlKey,
      altKey: altKey,
      metaKey: metaKey,
      bubbles: true,
    ),
  );
  if (target != null) {
    // `target` is read-only on real events; tests that need it dispatch the
    // event on the element instead. Kept for signature parity.
    (event as JSObject);
  }
  return event;
}
