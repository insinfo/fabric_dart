// Port of fabric.js `src/canvas/__tests__/SelectableCanvas.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/canvas/canvas.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

void main() {
  group('Canvas', () {
    group('invalidating `_objectsToRender`', () {
      test('initial state', () {
        final canvas = Canvas();
        expect(canvas.$objectsToRender, isNull);
      });

      test('mousedown', () {
        final canvas = Canvas();
        canvas.add([
          FabricObject({'width': 10, 'height': 10}),
        ]);
        canvas.$objectsToRender = [];
        canvas.getSelectionElement().dispatchEvent(web.MouseEvent(
            'mousedown', web.MouseEventInit(clientX: 5, clientY: 5)));
        expect(canvas.$objectsToRender, isNull);
        // release the document listeners added by the mousedown
        web.document.dispatchEvent(web.MouseEvent('mouseup'));
      });

      test('object added/removed', () {
        final canvas = Canvas();
        canvas.$objectsToRender = [];
        final object = FabricObject({'width': 10, 'height': 10});
        canvas.add([object]);
        expect(canvas.$objectsToRender, isNull);
        canvas.$objectsToRender = [];
        canvas.remove([object]);
        expect(canvas.$objectsToRender, isNull);
      });

      test('stack change', () {
        final canvas = Canvas();
        final object = FabricObject({'width': 10, 'height': 10});
        final object2 = FabricObject({
          'left': 5,
          'top': 5,
          'width': 10,
          'height': 10,
        });
        canvas.add([object, object2]);

        canvas.$objectsToRender = [];
        canvas.sendObjectBackwards(object2);
        expect(canvas.$objectsToRender, isNull);

        canvas.$objectsToRender = [];
        canvas.bringObjectForward(object2);
        expect(canvas.$objectsToRender, isNull);

        canvas.$objectsToRender = [];
        canvas.bringObjectToFront(object);
        expect(canvas.$objectsToRender, isNull);

        canvas.$objectsToRender = [];
        canvas.sendObjectToBack(object);
        expect(canvas.$objectsToRender, isNull);
      });
    });
  });
}
