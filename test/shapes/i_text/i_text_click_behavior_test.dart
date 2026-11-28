// Port of fabric.js `src/shapes/IText/IText-click-behavior.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/canvas/canvas.dart';
import 'package:fabric_dart/src/config.dart';
import 'package:fabric_dart/src/observable.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/shapes/group.dart';
import 'package:fabric_dart/src/shapes/i_text/i_text.dart';
import 'package:fabric_dart/src/util/animation/value_animation.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

import '../../support/matchers.dart';
import '../../support/utils.dart';

/// TS: `iText.initDelayedCursor = function () {}` and
/// `iText.renderCursorOrSelection = function () {}`.
class _NoCursorIText extends IText {
  _NoCursorIText(super.text);

  @override
  void initDelayedCursor([bool restart = false]) {}

  @override
  void renderCursorOrSelection() {}
}

/// TS: `iText._animateCursor = () => animate++` and
/// `iText.abortCursorAnimation = () => aborted++`.
class _CountingIText extends IText {
  _CountingIText(super.text, [super.options]);

  int animateCount = 0;
  int aborted = 0;

  @override
  ValueAnimation $animateCursor({
    required double toValue,
    required double duration,
    double? delay,
    void Function(
            dynamic value, dynamic valueProgress, dynamic durationProgress)?
        onComplete,
  }) {
    animateCount++;
    // a never started animation stands for the TS mock return value
    return ValueAnimation();
  }

  @override
  void abortCursorAnimation() {
    aborted++;
  }
}

/// TS `{ ...eventData, clientY }`: same pointer event with another clientY.
web.MouseEvent _withClientY(web.MouseEvent e, num clientY) =>
    createPointerEvent(
        clientX: e.clientX, clientY: clientY, target: e.target, type: e.type);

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

    test('doubleClickHandler', () async {
      final iText = IText('test need some word\nsecond line');
      iText.setPositionByOrigin(Point(0, 0), 'left', 'top');

      iText.canvas = canvas;

      var eventData = createPointerEvent(
          target: canvas.upperCanvasEl, clientX: 40, clientY: 10);

      iText.enterEditing();

      iText.doubleClickHandler(FabricEvent({'e': eventData}));

      expect(iText.selectionStart, 0, reason: 'dblClick selection start is');
      expect(iText.selectionEnd, 4, reason: 'dblClick selection end is');

      eventData = createPointerEvent(
          target: canvas.upperCanvasEl, clientX: 40, clientY: 60);

      iText.doubleClickHandler(FabricEvent({'e': eventData}));

      expect(iText.selectionStart, 20,
          reason: 'second dblClick selection start is');
      expect(iText.selectionEnd, 26,
          reason: 'second dblClick selection end is');
    });

    test('doubleClickHandler no editing', () {
      final iText = IText('test need some word\nsecond line');

      iText.canvas = canvas;

      final eventData = createPointerEvent(
          target: canvas.upperCanvasEl, clientX: 40, clientY: 10);

      iText.doubleClickHandler(FabricEvent({'e': eventData}));

      expect(iText.selectionStart, 0, reason: 'dblClick selection start is');
      expect(iText.selectionEnd, 0, reason: 'dblClick selection end is');
    });

    test('tripleClickHandler', () async {
      final iText = IText('test need some word\nsecond line');
      iText.setPositionByOrigin(Point(0, 0), 'left', 'top');

      iText.canvas = canvas;

      var eventData = createPointerEvent(
          target: canvas.upperCanvasEl, clientX: 40, clientY: 10);

      iText.enterEditing();

      iText.tripleClickHandler(FabricEvent({'e': eventData}));

      expect(iText.selectionStart, 0, reason: 'tripleClick selection start is');
      expect(iText.selectionEnd, 19, reason: 'tripleClick selection end is');

      eventData = createPointerEvent(
          target: canvas.upperCanvasEl, clientX: 40, clientY: 60);

      iText.tripleClickHandler(FabricEvent({'e': eventData}));

      expect(iText.selectionStart, 20,
          reason: 'second tripleClick selection start is');
      expect(iText.selectionEnd, 31,
          reason: 'second tripleClick selection end is');

      iText.exitEditing();
    });

    test('tripleClickHandler without editing', () {
      final iText = IText('test need some word\nsecond line');

      iText.canvas = canvas;

      final eventData = createPointerEvent(
          target: canvas.upperCanvasEl, clientX: 40, clientY: 10);

      iText.tripleClickHandler(FabricEvent({'e': eventData}));

      expect(iText.selectionStart, 0, reason: 'tripleClick selection start is');
      expect(iText.selectionEnd, 0, reason: 'tripleClick selection end is');
    });

    test('getSelectionStartFromPointer with scale', () {
      final eventData = createPointerEvent(
          target: canvas.upperCanvasEl, clientX: 70, clientY: 10);

      final iText = IText('test need some word\nsecond line', {
        'scaleX': 3,
        'scaleY': 2,
        'canvas': canvas,
      });
      iText.setPositionByOrigin(Point(0, 0), 'left', 'top');
      expect(iText.getSelectionStartFromPointer(eventData), 2, reason: 'index');
      expect(iText.getSelectionStartFromPointer(_withClientY(eventData, 20)), 2,
          reason: 'index');

      iText.set({'scaleX': 0.5, 'scaleY': 0.25});
      iText.setPositionByOrigin(Point(0, 0), 'left', 'top');

      expect(iText.getSelectionStartFromPointer(eventData), 9, reason: 'index');
      expect(
          iText.getSelectionStartFromPointer(_withClientY(eventData, 20)), 29,
          reason: 'index');

      iText.set({'scaleX': 1, 'scaleY': 1});
      iText.setPositionByOrigin(Point(0, 0), 'left', 'top');

      expect(iText.getSelectionStartFromPointer(eventData), 5, reason: 'index');
      expect(iText.getSelectionStartFromPointer(_withClientY(eventData, 20)), 5,
          reason: 'index');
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

      // For RTL the rightmost visual position is charIndex 0.
      // A click near the right edge should yield a lower charIndex than a click near the left edge.
      final rightClick = createPointerEvent(
          target: canvas.upperCanvasEl,
          clientX: jsRound(width * 0.95),
          clientY: 10);

      final leftClick = createPointerEvent(
          target: canvas.upperCanvasEl,
          clientX: jsRound(width * 0.05),
          clientY: 10);

      final rightIndex = iText.getSelectionStartFromPointer(rightClick);
      final leftIndex = iText.getSelectionStartFromPointer(leftClick);

      expect(rightIndex, lessThan(text.length / 2),
          reason: 'click near right edge gives low charIndex');
      expect(leftIndex, greaterThan(text.length / 2),
          reason: 'click near left edge gives high charIndex');
      expect(rightIndex, lessThan(leftIndex),
          reason:
              'right click should be at a lower index than left click for RTL');
    });

    test('mouse down aborts cursor animation', () {
      final iText = _CountingIText('test need some word\nsecond line', {
        'canvas': canvas,
      });

      canvas.setActiveObject(iText);
      iText.enterEditing();
      iText.$mouseDownHandler(FabricEvent({
        'e': createPointerEvent(target: canvas.upperCanvasEl),
      }));

      expect(iText.animateCount, 1, reason: 'called from enterEditing');
      expect(iText.aborted, 1, reason: 'called from render');
    });

    test('_mouseUpHandler on a selected object enter edit', () {
      final iText = _NoCursorIText('test');

      expect(iText.isEditing, isFalse, reason: 'iText not editing');

      iText.canvas = canvas;
      canvas.$activeObject = null;
      iText.selected = true;

      iText.mouseUpHandler(FabricEvent({'e': createPointerEvent()}));

      expect(iText.isEditing, isTrue, reason: 'iText entered editing');

      iText.exitEditing();
    });

    test(
        '_mouseUpHandler on a selected object does enter edit if there is an activeObject',
        () {
      final iText = _NoCursorIText('test');

      expect(iText.isEditing, isFalse, reason: 'iText not editing');

      iText.canvas = canvas;
      canvas.$activeObject = IText('test2');
      iText.selected = true;

      iText.mouseUpHandler(FabricEvent({'e': createPointerEvent()}));

      expect(iText.isEditing, isFalse,
          reason: 'iText should not enter editing');

      iText.exitEditing();
    });

    test('_mouseUpHandler on a selected text in a group does NOT enter editing',
        () {
      final iText = _NoCursorIText('test');

      expect(iText.isEditing, isFalse, reason: 'iText not editing');

      final group = Group([iText], {'subTargetCheck': false});

      canvas.add([group]);
      iText.selected = true;
      final evt = createPointerEvent(
          clientX: 1, clientY: 1, target: canvas.upperCanvasEl);
      canvas.$cacheTransformEventData(evt);
      canvas.$$onMouseUp(evt);
      expect(identical(canvas.$targetInfo!.target, group), isTrue,
          reason: 'group should be found as target');
      expect(iText.isEditing, isFalse,
          reason: 'iText should not enter editing');

      iText.exitEditing();
      canvas.$resetTransformEventData();
    });

    test('_mouseUpHandler on a text in a group', () {
      final iText = _NoCursorIText('test');

      expect(iText.isEditing, isFalse, reason: 'iText not editing');

      final group = Group([
        iText
      ], {
        'subTargetCheck': true,
        'interactive': true,
      });

      canvas.add([group]);
      iText.selected = true;

      canvas.$onMouseUp(createPointerEvent(
          clientX: 1, clientY: 1, target: canvas.upperCanvasEl));

      expect(iText.isEditing, isTrue, reason: 'iText should enter editing');

      iText.exitEditing();
      group.interactive = false;
      iText.selected = true;

      canvas.$onMouseUp(createPointerEvent(
          clientX: 1, clientY: 1, target: canvas.upperCanvasEl));

      expect(iText.isEditing, isFalse,
          reason: 'iText should not enter editing');
    });

    test('_mouseUpHandler on a corner of selected text DOES NOT enter edit',
        () {
      final iText = _NoCursorIText('test');

      expect(iText.isEditing, isFalse, reason: 'iText not editing');

      iText.canvas = canvas;
      iText.selected = true;
      iText.$$corner = 'mt';
      iText.setCoords();

      iText.mouseUpHandler(FabricEvent({'e': createPointerEvent()}));

      expect(iText.isEditing, isFalse,
          reason: 'iText should not enter editing');

      iText.exitEditing();
      canvas.renderAll();
    });

    for (final enableRetinaScaling in [true, false]) {
      group('enableRetinaScaling = $enableRetinaScaling', () {
        late Canvas testCanvas;
        late web.MouseEvent eventData;
        late IText iText;
        late int count;
        late int countCanvas;

        setUpAll(() {
          config.configure({'devicePixelRatio': 2});
        });

        tearDownAll(() {
          config.restoreDefaults();
        });

        setUp(() {
          testCanvas =
              Canvas(null, {'enableRetinaScaling': enableRetinaScaling});

          eventData = enableRetinaScaling
              ? createPointerEvent(
                  target: testCanvas.upperCanvasEl, clientX: 60, clientY: 30)
              : createPointerEvent(
                  target: testCanvas.upperCanvasEl, clientX: 30, clientY: 15);

          count = 0;
          countCanvas = 0;

          iText = IText('test test');
          iText.setPositionByOrigin(Point(0, 0), 'left', 'top');
          testCanvas.add([iText]);

          testCanvas.on('text:selection:changed', (_) {
            countCanvas++;
          });

          iText.on('selection:changed', (_) {
            count++;
          });
        });

        tearDown(() => testCanvas.dispose());

        test('click on editing itext make selection:changed fire', () async {
          expect(testCanvas.getActiveObject(), isNull,
              reason: 'no active object exist');
          expect(count, 0, reason: 'no selection:changed fired yet');
          expect(countCanvas, 0, reason: 'no text:selection:changed fired yet');

          testCanvas.$onMouseDown(eventData);
          testCanvas.$onMouseUp(eventData);

          expect(identical(testCanvas.getActiveObject(), iText), isTrue,
              reason: 'Itext got selected');
          expect(iText.isEditing, isFalse, reason: 'Itext is not editing yet');
          expect(count, 0, reason: 'no selection:changed fired yet');
          expect(countCanvas, 0, reason: 'no text:selection:changed fired yet');
          expect(iText.selectionStart, 0,
              reason: 'Itext did not set the selectionStart');
          expect(iText.selectionEnd, 0,
              reason: 'Itext did not set the selectionend');

          // make a little delay or it will act as double click and select everything
          await Future<void>.delayed(const Duration(milliseconds: 500));

          testCanvas.$onMouseDown(eventData);
          testCanvas.$onMouseUp(eventData);

          expect(iText.isEditing, isTrue, reason: 'Itext entered editing');
          expect(iText.selectionStart, 2,
              reason: 'Itext set the selectionStart');
          expect(iText.selectionEnd, 2, reason: 'Itext set the selectionend');
          expect(count, 1, reason: 'no selection:changed fired yet');
          expect(countCanvas, 1, reason: 'no text:selection:changed fired yet');
        });
      });
    }
  });
}
