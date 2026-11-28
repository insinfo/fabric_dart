// Port of fabric.js `src/controls/polyControl.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/canvas/canvas.dart';
import 'package:fabric_dart/src/common_methods.dart';
import 'package:fabric_dart/src/controls/poly_control.dart';
import 'package:fabric_dart/src/event_type_defs.dart';
import 'package:fabric_dart/src/observable.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/shapes/polygon.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

import '../support/dom_events.dart';

web.MouseEvent _mouse(String type, int x, int y) =>
    web.MouseEvent(type, web.MouseEventInit(clientX: x, clientY: y));

/// TS `vi.spyOn(poly, 'set')`.
class _SpySetPolygon extends Polygon {
  _SpySetPolygon(super.points, [super.options]);

  bool spying = false;
  final List<List<Object?>> setCalls = [];

  @override
  CommonMethods set(Object key, [Object? value]) {
    if (spying) setCalls.add([key, value]);
    return super.set(key, value);
  }
}

void main() {
  group('polyControl', () {
    test('should fire events', () {
      final controls = createPolyControls(4);
      final poly = _SpySetPolygon(
        [Point(), Point(50, 0), Point(50, 50), Point(0, 50)],
        {'controls': controls},
      );
      expect(poly.controls, same(controls));
      poly.spying = true;
      final canvas = Canvas();
      canvas.add([poly]);
      canvas.setActiveObject(poly);
      final spy = <FabricEvent>[];
      poly.on('modifyPoly', (e) => spy.add(e));
      poly.on('modified', (e) => spy.add(e));
      dispatchChecked(
          canvas.getSelectionElement(), _mouse('mousedown', 50, 50));
      canvas.$setupCurrentTransform(_mouse('mousedown', 50, 50), poly, true);
      dispatchChecked(web.document, _mouse('mousemove', 55, 55));
      dispatchChecked(web.document, _mouse('mouseup', 55, 55));

      expect(
        spy.map((e) => (e['transform'] as Transform).action).toList(),
        ['modifyPoly', 'modifyPoly'],
      );
      expect(
        poly.setCalls.any((c) => c[0] == 'dirty' && c[1] == true),
        isTrue,
        reason:
            'call set method with dirty for cache invalidation of point changes that do not change polygon size',
      );
    });
  });
}
