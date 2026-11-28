// Port of fabric.js `src/shapes/IText/IText-click-behavior.spec.ts`
// (subset: double/triple click selection, pointer -> index mapping,
// mouseUp enter editing).
@TestOn('browser')
library;

import 'package:fabric_dart/src/canvas/canvas.dart';
import 'package:fabric_dart/src/observable.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/shapes/i_text/i_text.dart';
import 'package:test/test.dart';

import '../../support/utils.dart';

void main() {
  group('iText click interaction', () {
    late Canvas canvas;

    setUpAll(() {
      canvas = Canvas(null, {'enableRetinaScaling': false});
    });

    tearDownAll(() => canvas.dispose());

    tearDown(() {
      canvas.clear();
      canvas.cancelRequestedRender();
    });

    test('doubleClickHandler', () {
      final iText = IText('test need some word\nsecond line');
      iText.setPositionByOrigin(Point(0, 0), 'left', 'top');
      iText.canvas = canvas;
      iText.enterEditing();
      iText.doubleClickHandler(FabricEvent({
        'e': createPointerEvent(
            target: canvas.upperCanvasEl, clientX: 40, clientY: 10),
      }));
      expect(iText.selectionStart, 0);
      expect(iText.selectionEnd, 4);
      iText.doubleClickHandler(FabricEvent({
        'e': createPointerEvent(
            target: canvas.upperCanvasEl, clientX: 40, clientY: 60),
      }));
      expect(iText.selectionStart, 20);
      expect(iText.selectionEnd, 26);
      iText.exitEditing();
    });

    test('doubleClickHandler no editing', () {
      final iText = IText('test need some word\nsecond line');
      iText.canvas = canvas;
      iText.doubleClickHandler(FabricEvent({
        'e': createPointerEvent(
            target: canvas.upperCanvasEl, clientX: 40, clientY: 10),
      }));
      expect(iText.selectionStart, 0);
      expect(iText.selectionEnd, 0);
    });

    test('tripleClickHandler', () {
      final iText = IText('test need some word\nsecond line');
      iText.setPositionByOrigin(Point(0, 0), 'left', 'top');
      iText.canvas = canvas;
      iText.enterEditing();
      iText.tripleClickHandler(FabricEvent({
        'e': createPointerEvent(
            target: canvas.upperCanvasEl, clientX: 40, clientY: 10),
      }));
      expect(iText.selectionStart, 0);
      expect(iText.selectionEnd, 19);
      iText.tripleClickHandler(FabricEvent({
        'e': createPointerEvent(
            target: canvas.upperCanvasEl, clientX: 40, clientY: 60),
      }));
      expect(iText.selectionStart, 20);
      expect(iText.selectionEnd, 31);
      iText.exitEditing();
    });

    test('getSelectionStartFromPointer with scale', () {
      final event = createPointerEvent(
          target: canvas.upperCanvasEl, clientX: 70, clientY: 10);
      final event2 = createPointerEvent(
          target: canvas.upperCanvasEl, clientX: 70, clientY: 20);
      final iText = IText('test need some word\nsecond line', {
        'scaleX': 3,
        'scaleY': 2,
        'canvas': canvas,
      });
      iText.setPositionByOrigin(Point(0, 0), 'left', 'top');
      expect(iText.getSelectionStartFromPointer(event), 2);
      expect(iText.getSelectionStartFromPointer(event2), 2);

      iText.set({'scaleX': 0.5, 'scaleY': 0.25});
      iText.setPositionByOrigin(Point(0, 0), 'left', 'top');
      expect(iText.getSelectionStartFromPointer(event), 9);
      expect(iText.getSelectionStartFromPointer(event2), 29);

      iText.set({'scaleX': 1, 'scaleY': 1});
      iText.setPositionByOrigin(Point(0, 0), 'left', 'top');
      expect(iText.getSelectionStartFromPointer(event), 5);
      expect(iText.getSelectionStartFromPointer(event2), 5);
    });

    test(
        'getSelectionStartFromPointer with RTL direction places cursor in correct order',
        () {
      const text = 'test text';
      final iText = IText(text, {
        'direction': 'rtl',
        'textAlign': 'right',
        'canvas': canvas,
      });
      iText.setPositionByOrigin(Point(0, 0), 'left', 'top');
      final width = iText.width;
      final rightIndex = iText.getSelectionStartFromPointer(createPointerEvent(
          target: canvas.upperCanvasEl,
          clientX: (width * 0.95).round(),
          clientY: 10));
      final leftIndex = iText.getSelectionStartFromPointer(createPointerEvent(
          target: canvas.upperCanvasEl,
          clientX: (width * 0.05).round(),
          clientY: 10));
      expect(rightIndex, lessThan(text.length / 2));
      expect(leftIndex, greaterThan(text.length / 2));
      expect(rightIndex, lessThan(leftIndex));
    });

    test('_mouseUpHandler on a selected object enter edit', () {
      final iText = IText('test');
      expect(iText.isEditing, isFalse);
      iText.canvas = canvas;
      canvas.$activeObject = null;
      iText.selected = true;
      iText.mouseUpHandler(FabricEvent({'e': createPointerEvent()}));
      expect(iText.isEditing, isTrue);
      iText.exitEditing();
    });

    test('_mouseUpHandler does not enter edit if there is another activeObject',
        () {
      final iText = IText('test');
      iText.canvas = canvas;
      canvas.$activeObject = IText('test2');
      iText.selected = true;
      iText.mouseUpHandler(FabricEvent({'e': createPointerEvent()}));
      expect(iText.isEditing, isFalse);
      canvas.$activeObject = null;
    });
  });
}
