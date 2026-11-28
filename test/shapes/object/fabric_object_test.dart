// Port of fabric.js `src/shapes/Object/FabricObject.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/canvas/static_canvas.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:test/test.dart';

void main() {
  group('FabricObject', () {
    test('setCoords should calculate control coords only if canvas ref is set',
        () {
      final object = FabricObject();
      expect(object.aCoords, isNull);
      // PORT NOTE: `oCoords` is a non-nullable map in the port, an empty map
      // stands for TS `undefined`.
      expect(object.oCoords, isEmpty);
      object.setCoords();
      expect(object.aCoords, isNotNull);
      expect(object.oCoords, isEmpty);
      // TS mock canvas `{ getZoom: () => 1 }` -> a real StaticCanvas (zoom 1).
      object.canvas = StaticCanvas(null, {'enableRetinaScaling': false});
      object.setCoords();
      expect(object.aCoords, isNotNull);
      expect(object.oCoords, isNotEmpty);
    });
  });
}
