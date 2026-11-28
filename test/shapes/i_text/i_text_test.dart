// Port of fabric.js `src/shapes/IText/IText.test.ts`
// (+ `__snapshots__/IText.test.ts.snap`).
@TestOn('browser')
library;

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:fabric_dart/src/canvas/canvas.dart';
import 'package:fabric_dart/src/config.dart';
import 'package:fabric_dart/src/constants.dart';
import 'package:fabric_dart/src/observable.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/shapes/group.dart';
import 'package:fabric_dart/src/shapes/i_text/i_text.dart';
import 'package:fabric_dart/src/shapes/text/text.dart';
import 'package:fabric_dart/src/util/animation/value_animation.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

import '../../support/utils.dart';

final Map<String, dynamic> ITEXT_OBJECT = {
  'version': VERSION,
  'type': 'IText',
  'originX': 'left',
  'originY': 'top',
  'left': 0,
  'top': 0,
  'width': 20,
  'height': 45.2,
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
  'text': 'x',
  'fontSize': 40,
  'fontWeight': 'normal',
  'fontFamily': 'Times New Roman',
  'fontStyle': 'normal',
  'lineHeight': 1.3,
  'underline': false,
  'overline': false,
  'linethrough': false,
  'textAlign': LEFT,
  'backgroundColor': '',
  'textBackgroundColor': '',
  'fillRule': 'nonzero',
  'paintFirst': 'fill',
  'globalCompositeOperation': 'source-over',
  'skewX': 0,
  'skewY': 0,
  'charSpacing': 0,
  'styles': [],
  'strokeUniform': false,
  'direction': LTR,
  'pathStartOffset': 0,
  'pathSide': LEFT,
  'pathAlign': 'baseline',
  'textDecorationThickness': 66.67,
};

/// vitest `toEqual` ignores `undefined` properties (`path`,
/// `textDecorationColor`).
Map<String, dynamic> withoutUndefined(Map<String, dynamic> m) =>
    Map<String, dynamic>.of(m)
      ..removeWhere(
          (k, v) => v == null && (k == 'path' || k == 'textDecorationColor'));

/// TS mock canvas `{ contextTop: { fillRect }, getZoom }`: a real canvas whose
/// zoom is mocked and whose `contextTop.fillRect` is replaced by a recorder.
class _MockZoomCanvas extends Canvas {
  _MockZoomCanvas(this.zoom) : super(null, {'renderOnAddRemove': false});

  final double zoom;
  final List<List<double>> fillRectCalls = [];

  void mockFillRect() {
    (contextTop as JSObject)['fillRect'] =
        ((JSNumber x, JSNumber y, JSNumber w, JSNumber h) {
      fillRectCalls.add([
        x.toDartDouble,
        y.toDartDouble,
        w.toDartDouble,
        h.toDartDouble,
      ]);
    }).toJS;
  }

  @override
  double getZoom() => zoom;
}

const Map<String, Map<String, String>> _cursorSnapshots = {
  'group scaled by 1 and rotated by 0 , text scaled by 1 and rotated by 0, and canvas zoomed by 1':
      {'height': '40.000', 'width': '100.000'},
  'group scaled by 1 and rotated by 0 , text scaled by 2 and rotated by 0, and canvas zoomed by 50':
      {'height': '40.000', 'width': '1.000'},
  'group scaled by 200 and rotated by 0 , text scaled by 1 and rotated by 0, and canvas zoomed by 0.005':
      {'height': '40.000', 'width': '100.000'},
  'group scaled by 200 and rotated by 0 , text scaled by 1 and rotated by 0, and canvas zoomed by 1':
      {'height': '40.000', 'width': '0.500'},
  'group scaled by 200 and rotated by 0 , text scaled by 2 and rotated by 90, and canvas zoomed by 0.005':
      {'height': '40.000', 'width': '50.000'},
  'group scaled by 200 and rotated by 30 , text scaled by 1 and rotated by 30, and canvas zoomed by 50':
      {'height': '40.000', 'width': '0.010'},
  'group scaled by 200 and rotated by 45 , text scaled by 2 and rotated by 0, and canvas zoomed by 1':
      {'height': '40.000', 'width': '0.250'},
};

/// JS number to string (`${1/200}` → `0.005`, `${50}` → `50`).
String _js(num v) => v == v.truncate() ? '${v.truncate()}' : '$v';

void main() {
  group('IText', () {
    late Canvas canvas;

    setUp(() {
      canvas = Canvas();
    });

    tearDown(() {
      canvas.clear();
      canvas.cancelRequestedRender();
      config.clearFonts();
    });

    group('cursor drawing width', () {
      for (final c in const [
        (scale: 1.0, zoom: 1.0, textScale: 1.0, angle: 0.0, textAngle: 0.0),
        (scale: 1.0, zoom: 50.0, textScale: 2.0, angle: 0.0, textAngle: 0.0),
        (scale: 200.0, zoom: 1.0, textScale: 2.0, angle: 45.0, textAngle: 0.0),
        (scale: 200.0, zoom: 1.0, textScale: 1.0, angle: 0.0, textAngle: 0.0),
        (
          scale: 200.0,
          zoom: 50.0,
          textScale: 1.0,
          angle: 30.0,
          textAngle: 30.0
        ),
        (
          scale: 200.0,
          zoom: 1 / 200,
          textScale: 1.0,
          angle: 0.0,
          textAngle: 0.0
        ),
        (
          scale: 200.0,
          zoom: 1 / 200,
          textScale: 2.0,
          angle: 0.0,
          textAngle: 90.0
        ),
      ]) {
        final name =
            'group scaled by ${_js(c.scale)} and rotated by ${_js(c.angle)} , text scaled by ${_js(c.textScale)} and rotated by ${_js(c.textAngle)}, and canvas zoomed by ${_js(c.zoom)}';
        test(name, () async {
          final text = IText('testing', {
            'cursorWidth': 100,
            'angle': c.textAngle,
            'scaleX': c.textScale,
            'scaleY': c.textScale,
          });
          final group = Group([text]);
          group.set({'scaleX': c.scale, 'scaleY': c.scale, 'angle': c.angle});
          group.setCoords();
          final mockCanvas = _MockZoomCanvas(c.zoom)..mockFillRect();
          addTearDown(mockCanvas.dispose);
          text.canvas = mockCanvas;

          text.renderCursorAt(1);
          final call = mockCanvas.fillRectCalls[0];
          expect({
            'width': call[2].toStringAsFixed(3),
            'height': call[3].toStringAsFixed(3),
          }, equals(_cursorSnapshots[name]));
        });
      }
    });

    group('Interaction with mouse and editing', () {
      test('_mouseDownHandlerBefore set up selected property', () {
        final iText = IText('test need some word\nsecond line');
        iText.canvas = Canvas();
        // PORT NOTE: TS `selected` is `undefined` until first set; the Dart
        // field is a non-nullable bool initialised to `false` (same falsy
        // semantics).
        expect(iText.selected, isFalse);
        iText.$mouseDownHandler(FabricEvent({
          'e': createPointerEvent(button: 0),
          'alreadySelected': false,
        }));
        expect(iText.selected, isFalse);
        iText.$mouseDownHandler(FabricEvent({
          'e': createPointerEvent(),
          'alreadySelected': true,
        }));
        expect(iText.selected, isTrue);
      });
    });

    test('constructor', () {
      final iText = IText('test');
      expect(iText, isA<IText>(), reason: 'should be instance of IText');
      expect(iText, isA<FabricText>(),
          reason: 'should be instance of FabricText');
    });

    test('initial properties', () {
      final iText = IText('test');
      expect(iText, isA<IText>(), reason: 'should be instance of IText');
      expect(iText.text, 'test', reason: 'text should be set to test');
      expect(iText.constructorType, 'IText',
          reason: 'constructor type should be IText');
      expect(iText.styles, equals({}), reason: 'styles should be empty object');
    });

    test('fromObject', () async {
      final iText = await IText.fromObject(ITEXT_OBJECT);
      expect(iText, isA<IText>(), reason: 'should be instance of IText');
      expect(withoutUndefined(iText.toObject()), equals(ITEXT_OBJECT),
          reason: 'object should match the reference');
    });

    test('lineHeight with single line', () {
      final text = IText('text with one line');
      text.lineHeight = 2;
      text.initDimensions();
      final height = text.height;
      text.lineHeight = 0.5;
      text.initDimensions();
      final heightNew = text.height;
      expect(height, heightNew,
          reason: 'text height does not change with one single line');
    });

    test('lineHeight with multi line', () {
      final text = IText('text with\ntwo lines');
      text.lineHeight = 0.1;
      text.initDimensions();
      final height = text.height;
      final minimumHeight = text.fontSize * text.$fontSizeMult;
      expect(height > minimumHeight, isTrue,
          reason: 'text height is always bigger than minimum Height');
    });

    test('toObject', () {
      final stylesObject = {
        0: {
          0: {'fill': 'red'},
          1: {'textDecoration': 'underline'},
        },
      };
      final stylesArray = [
        {
          'start': 0,
          'end': 1,
          'style': {'fill': 'red'},
        },
        {
          'start': 1,
          'end': 2,
          'style': {'textDecoration': 'underline'},
        },
      ];
      final iText = IText('test', {'styles': stylesObject});
      final obj = iText.toObject();
      final styles = obj['styles'] as List;
      expect(styles, equals(stylesArray),
          reason: 'object styles array should match expected styles');
      expect(identical(styles[0], stylesArray[0]), isFalse,
          reason: 'object styles should be a clone');
      expect(identical(styles[1], stylesArray[1]), isFalse,
          reason: 'object styles should be a clone');
      expect(identical(styles[0]['style'], stylesArray[0]['style']), isFalse,
          reason: 'object style should be a clone');
      expect(identical(styles[1]['style'], stylesArray[1]['style']), isFalse,
          reason: 'object style should be a clone');
      expect(styles[0], equals(stylesArray[0]),
          reason: 'object style should match reference');
      expect(styles[1], equals(stylesArray[1]),
          reason: 'object style should match reference');
      expect(styles[0]['style'], equals(stylesArray[0]['style']),
          reason: 'object style should match reference');
      expect(styles[1]['style'], equals(stylesArray[1]['style']),
          reason: 'object style should match reference');
    });

    test('setSelectionStart', () {
      final iText = IText('test');
      expect(iText.selectionStart, 0,
          reason: 'initial selectionStart should be 0');
      iText.setSelectionStart(3);
      expect(iText.selectionStart, 3,
          reason: 'selectionStart should be set to 3');
      expect(iText.selectionEnd, 0, reason: 'selectionEnd should remain 0');
    });

    test('empty itext', () {
      final iText = IText('');
      expect(iText.width, iText.cursorWidth,
          reason: 'width should equal cursorWidth');
    });

    test('setSelectionEnd', () {
      final iText = IText('test');
      expect(iText.selectionEnd, 0, reason: 'initial selectionEnd should be 0');
      iText.setSelectionEnd(3);
      expect(iText.selectionEnd, 3, reason: 'selectionEnd should be set to 3');
      expect(iText.selectionStart, 0, reason: 'selectionStart should remain 0');
    });

    test('get2DCursorLocation', () {
      final iText = IText('test\nfoo\nbarbaz');
      var loc = iText.get2DCursorLocation();
      expect(loc.lineIndex, 0, reason: 'initial line index should be 0');
      expect(loc.charIndex, 0, reason: 'initial char index should be 0');

      // 'tes|t'
      iText.selectionStart = iText.selectionEnd = 3;
      loc = iText.get2DCursorLocation();
      expect(loc.lineIndex, 0,
          reason: 'line index for cursor position 3 should be 0');
      expect(loc.charIndex, 3,
          reason: 'char index for cursor position 3 should be 3');

      // test
      // fo|o
      iText.selectionStart = iText.selectionEnd = 7;
      loc = iText.get2DCursorLocation();
      expect(loc.lineIndex, 1,
          reason: 'line index for cursor position 7 should be 1');
      expect(loc.charIndex, 2,
          reason: 'char index for cursor position 7 should be 2');

      // test
      // foo
      // barba|z
      iText.selectionStart = iText.selectionEnd = 14;
      loc = iText.get2DCursorLocation();
      expect(loc.lineIndex, 2,
          reason: 'line index for cursor position 14 should be 2');
      expect(loc.charIndex, 5,
          reason: 'char index for cursor position 14 should be 5');
    });

    test('isEmptyStyles', () {
      var iText = IText('test');
      expect(iText.isEmptyStyles(), isTrue,
          reason: 'styles should be empty initially');

      iText = IText('test', {
        'styles': {
          0: {0: {}},
          1: {0: {}, 1: {}},
        },
      });
      expect(iText.isEmptyStyles(), isTrue,
          reason: 'styles with empty objects should be considered empty');

      iText = IText('test', {
        'styles': {
          0: {0: {}},
          1: {
            0: {'fill': 'red'},
            1: {},
          },
        },
      });
      expect(iText.isEmptyStyles(), isFalse,
          reason: 'styles with properties should not be considered empty');
    });

    test('selectAll', () {
      final iText = IText('test');
      iText.selectAll();
      expect(iText.selectionStart, 0,
          reason: 'selectionStart should be 0 after selectAll');
      expect(iText.selectionEnd, 4,
          reason: 'selectionEnd should be 4 after selectAll');

      iText.selectionStart = 1;
      iText.selectionEnd = 2;
      iText.selectAll();
      expect(iText.selectionStart, 0,
          reason: 'selectionStart should be 0 after second selectAll');
      expect(iText.selectionEnd, 4,
          reason: 'selectionEnd should be 4 after second selectAll');

      expect(identical(iText.selectAll(), iText), isTrue,
          reason: 'selectAll should be chainable');
    });

    test('getSelectedText', () {
      final iText = IText('test\nfoobarbaz');
      iText.selectionStart = 1;
      iText.selectionEnd = 10;
      expect(iText.getSelectedText(), 'est\nfooba',
          reason: 'should return the selected text');
      iText.selectionStart = iText.selectionEnd = 3;
      expect(iText.getSelectedText(), '',
          reason: 'should return empty string when selection is collapsed');
    });

    test('enterEditing, exitEditing', () {
      final iText = IText('test');
      expect(iText.isEditing, isFalse,
          reason: 'should not be in editing mode initially');
      iText.enterEditing();
      expect(iText.isEditing, isTrue,
          reason: 'should be in editing mode after enterEditing');
      iText.exitEditing();
      expect(iText.isEditing, isFalse,
          reason: 'should not be in editing mode after exitEditing');
      iText.abortCursorAnimation();
    });

    test('enterEditing, exitEditing and saved props', () {
      final iText = IText('test');
      final savedProps = {
        'hasControls': iText.hasControls,
        'borderColor': iText.borderColor,
        'lockMovementX': iText.lockMovementX,
        'lockMovementY': iText.lockMovementY,
        'hoverCursor': iText.hoverCursor,
        'selectable': iText.selectable,
        'defaultCursor': (iText.canvas as Canvas?)?.defaultCursor,
        'moveCursor': (iText.canvas as Canvas?)?.moveCursor,
      };

      iText.enterEditing();
      expect(iText.$savedProps, equals(savedProps),
          reason: 'iText saves a copy of important props');
      expect(iText.selectable, isFalse, reason: 'selectable is set to false');
      expect(iText.hasControls, isFalse, reason: 'hasControls is set to false');
      expect(iText.lockMovementX, isTrue,
          reason: 'lockMovementX is set to true');
      expect(iText.$savedProps!['lockMovementX'], isFalse,
          reason: 'lockMovementX is set to false originally');

      iText.set({'hasControls': true, 'lockMovementX': true});
      expect(iText.hasControls, isFalse,
          reason: 'hasControls is still set to false');
      expect(iText.$savedProps!['lockMovementX'], isTrue,
          reason: 'lockMovementX should have been set to true');

      iText.exitEditing();
      expect(iText.$savedProps, isNull, reason: 'removed ref');
      iText.abortCursorAnimation();
      expect(iText.selectable, isTrue,
          reason: 'selectable is set back to true');
      expect(iText.hasControls, isTrue,
          reason: 'hasControls is set back to true');
      expect(iText.lockMovementX, isTrue,
          reason:
              'lockMovementX is set back to true, after changing saved props');

      iText.selectable = false;
      iText.enterEditing();
      iText.exitEditing();
      expect(iText.selectable, isFalse,
          reason: 'selectable is set back to initial value');
      iText.abortCursorAnimation();
    });

    test('event firing', () {
      final iText = IText('test');
      var enter = 0;
      var exit = 0;
      var modify = 0;

      iText.on('editing:entered', (_) => enter++);
      iText.on('editing:exited', (_) => exit++);
      iText.on('modified', (_) => modify++);

      iText.enterEditing();
      expect(enter, 1, reason: 'editing:entered event should have fired once');
      expect(exit, 0, reason: 'editing:exited event should not have fired');
      expect(modify, 0, reason: 'modified event should not have fired');

      iText.exitEditing();
      expect(enter, 1, reason: 'editing:entered event count should remain 1');
      expect(exit, 1, reason: 'editing:exited event should have fired once');
      expect(modify, 0, reason: 'modified event should not have fired');

      iText.enterEditing();
      expect(enter, 2, reason: 'editing:entered event should have fired again');
      expect(exit, 1, reason: 'editing:exited event count should remain 1');
      expect(modify, 0, reason: 'modified event should not have fired');

      iText.text = 'Test+';
      iText.exitEditing();
      expect(enter, 2, reason: 'editing:entered event count should remain 2');
      expect(exit, 2, reason: 'editing:exited event should have fired again');
      expect(modify, 1, reason: 'modified event should have fired once');
      iText.abortCursorAnimation();
    });

    test('insertNewlineStyleObject', () {
      final iText = IText('test\n2');
      iText.insertNewlineStyleObject(0, 4, 1);
      expect(iText.styles, equals({}), reason: 'does not insert empty styles');

      iText.styles = {
        1: {
          0: {'fill': 'blue'}
        }
      };
      iText.insertNewlineStyleObject(0, 4, 1);
      expect(
          iText.styles,
          equals({
            2: {
              0: {'fill': 'blue'}
            },
          }),
          reason: 'correctly shift styles');
    });

    test('insertNewlineStyleObject with existing style', () {
      final iText = IText('test\n2');
      iText.styles = {
        0: {
          3: {'fill': 'red'}
        },
        1: {
          0: {'fill': 'blue'}
        },
      };
      iText.insertNewlineStyleObject(0, 4, 3);
      expect(
          iText.styles[4],
          equals({
            0: {'fill': 'blue'}
          }),
          reason: 'correctly shift styles 3 lines');
      expect(
          iText.styles[3],
          equals({
            0: {'fill': 'red'}
          }),
          reason: 'correctly copied previous style line 3');
      expect(
          iText.styles[2],
          equals({
            0: {'fill': 'red'}
          }),
          reason: 'correctly copied previous style line 2');
      expect(
          iText.styles[1],
          equals({
            0: {'fill': 'red'}
          }),
          reason: 'correctly copied previous style line 1');
    });

    test('shiftLineStyles', () {
      Map<int, Map<String, dynamic>> line() => {
            0: {'fill': 'red'},
            1: {'fill': 'red'},
            2: {'fill': 'red'},
            3: {'fill': 'red'},
          };
      final iText = IText('test\ntest\ntest', {
        'styles': {1: line()},
      });
      iText.shiftLineStyles(0, 1);
      expect(iText.styles, equals({2: line()}),
          reason: 'styles should shift down one line');
      iText.shiftLineStyles(0, -1);
      expect(iText.styles, equals({1: line()}),
          reason: 'styles should shift back to original line');
    });

    test('selectWord', () {
      final iText = IText('test foo bar-baz\n\nqux');
      iText.selectWord(1);
      expect(iText.selectionStart, 0,
          reason: 'selection should start at beginning of word');
      expect(iText.selectionEnd, 4,
          reason: 'selection should end at end of word');

      iText.selectWord(7);
      expect(iText.selectionStart, 5,
          reason: 'selection should start at beginning of word');
      expect(iText.selectionEnd, 8,
          reason: 'selection should end at end of word');

      iText.selectWord(17);
      expect(iText.selectionStart, 17,
          reason: 'selection should be on newline');
      expect(iText.selectionEnd, 17, reason: 'selection should be on newline');
    });

    test('selectLine', () {
      final iText = IText('test foo bar-baz\nqux');
      iText.selectLine(6);
      expect(iText.selectionStart, 0,
          reason: 'selection should start at beginning of line');
      expect(iText.selectionEnd, 16,
          reason: 'selection should end at end of line');

      iText.selectLine(18);
      expect(iText.selectionStart, 17,
          reason: 'selection should start at beginning of line');
      expect(iText.selectionEnd, 20,
          reason: 'selection should end at end of line');
    });

    test('findWordBoundaryLeft', () {
      final iText = IText('test foo bar-baz\nqux');
      expect(iText.findWordBoundaryLeft(3), 0,
          reason: 'boundary for position 3 (tes|t) should be 0');
      expect(iText.findWordBoundaryLeft(20), 17,
          reason: 'boundary for position 20 (qux|) should be 17');
      expect(iText.findWordBoundaryLeft(6), 5,
          reason: 'boundary for position 6 (f|oo) should be 5');
      expect(iText.findWordBoundaryLeft(11), 9,
          reason: 'boundary for position 11 (ba|r-baz) should be 9');
    });

    test('findWordBoundaryRight', () {
      final iText = IText('test foo bar-baz\nqux');
      expect(iText.findWordBoundaryRight(3), 4,
          reason: 'boundary for position 3 (tes|t) should be 4');
      expect(iText.findWordBoundaryRight(17), 20,
          reason: 'boundary for position 17 (|qux) should be 20');
      expect(iText.findWordBoundaryRight(6), 8,
          reason: 'boundary for position 6 (f|oo) should be 8');
      expect(iText.findWordBoundaryRight(11), 16,
          reason: 'boundary for position 11 (ba|r-baz) should be 16');
    });

    test('findLineBoundaryLeft', () {
      final iText = IText('test foo bar-baz\nqux');
      expect(iText.findLineBoundaryLeft(3), 0,
          reason: 'boundary for position 3 (tes|t) should be 0');
      expect(iText.findLineBoundaryLeft(20), 17,
          reason: 'boundary for position 20 (qux|) should be 17');
    });

    test('findLineBoundaryRight', () {
      final iText = IText('test foo bar-baz\nqux');
      expect(iText.findLineBoundaryRight(3), 16,
          reason: 'boundary for position 3 (tes|t) should be 16');
      expect(iText.findLineBoundaryRight(17), 20,
          reason: 'boundary for position 17 (|qux) should be 20');
    });

    Map<int, Map<int, Map<String, dynamic>>> decorationStyles() => {
          0: {
            0: {'textDecoration': 'underline'},
            2: {'textDecoration': 'overline'},
            4: {'textBackgroundColor': '#ffc'},
          },
          1: {
            0: {'fill': 'red'},
            1: {'fill': 'green'},
            2: {'fill': 'blue'},
          },
        };

    test('getSelectionStyles with no arguments', () {
      final iText =
          IText('test foo bar-baz\nqux', {'styles': decorationStyles()});
      iText.selectionStart = 0;
      iText.selectionEnd = 0;
      expect(iText.getSelectionStyles(), equals([]),
          reason: 'should return empty array when no selection');

      iText.selectionStart = 2;
      iText.selectionEnd = 3;
      expect(
          iText.getSelectionStyles(),
          equals([
            {'textDecoration': 'overline'}
          ]),
          reason: 'should return styles for the selected character');

      iText.selectionStart = 17;
      iText.selectionEnd = 18;
      expect(
          iText.getSelectionStyles(),
          equals([
            {'fill': 'red'}
          ]),
          reason: 'should return styles for character at position 17');
    });

    test('getSelectionStyles with 2 args', () {
      final iText =
          IText('test foo bar-baz\nqux', {'styles': decorationStyles()});
      expect(
          iText.getSelectionStyles(0, 2),
          equals([
            {'textDecoration': 'underline'},
            {},
          ]),
          reason: 'should return styles for positions 0 and 1');
    });

    test('setSelectionStyles', () {
      final iText = IText('test foo bar-baz\nqux', {
        'styles': {
          0: {
            0: {'fill': '#112233'},
            2: {'stroke': '#223344'},
          },
        },
      });
      iText.setSelectionStyles({'fill': 'red', 'stroke': 'yellow'});
      expect(iText.styles[0]![0], equals({'fill': '#112233'}),
          reason: 'styles should not change without selection');

      iText.selectionEnd = 0;
      iText.selectionEnd = 1;
      iText.setSelectionStyles({'fill': 'red', 'stroke': 'yellow'});
      expect(iText.styles[0]![0], equals({'fill': 'red', 'stroke': 'yellow'}),
          reason: 'styles should be applied to character at position 0');

      iText.selectionStart = 2;
      iText.selectionEnd = 3;
      iText.setSelectionStyles({'fill': '#998877', 'stroke': 'yellow'});
      expect(
          iText.styles[0]![2], equals({'fill': '#998877', 'stroke': 'yellow'}),
          reason: 'styles should be applied to character at position 2');
    });

    test('getCurrentCharFontSize', () {
      final iText = IText('test foo bar-baz\nqux', {
        'styles': {
          0: {
            0: {'fontSize': 20},
            1: {'fontSize': 60},
          },
        },
      });
      iText.selectionStart = 0;
      expect(iText.getCurrentCharFontSize(), 20,
          reason: 'should return fontSize of character at position 0');
      iText.selectionStart = 1;
      expect(iText.getCurrentCharFontSize(), 20,
          reason: 'should return fontSize of character at position 1');
      iText.selectionStart = 2;
      expect(iText.getCurrentCharFontSize(), 60,
          reason: 'should return fontSize of character at position 2');
      iText.selectionStart = 3;
      expect(iText.getCurrentCharFontSize(), 40,
          reason: 'should return default fontSize when style not defined');
    });

    test('getCurrentCharColor', () {
      final iText = IText('test foo bar-baz\nqux', {
        'styles': {
          0: {
            0: {'fill': 'red'},
            1: {'fill': 'green'},
          },
        },
        'fill': '#333',
      });
      iText.selectionStart = 0;
      expect(iText.getCurrentCharColor(), 'red',
          reason: 'should return color of character at position 0');
      iText.selectionStart = 1;
      expect(iText.getCurrentCharColor(), 'red',
          reason: 'should return color of character at position 1');
      iText.selectionStart = 2;
      expect(iText.getCurrentCharColor(), 'green',
          reason: 'should return color of character at position 2');
      iText.selectionStart = 3;
      expect(iText.getCurrentCharColor(), '#333',
          reason: 'should return default color when style not defined');
    });

    String svgStyleText(String svgString) {
      final doc =
          web.DOMParser().parseFromString(svgString.toJS, 'image/svg+xml');
      return (doc.getElementsByTagName('style').item(0)!.firstChild!
              as web.CharacterData)
          .data;
    }

    test('toSVGWithFonts', () {
      final iText = IText('test foo bar-baz\nqux', {
        'styles': {
          0: {
            0: {'fill': '#112233'},
            2: {'stroke': '#223344', 'fontFamily': 'Engagement'},
            3: {'backgroundColor': '#00FF00'},
          },
        },
        'fontFamily': 'Plaster',
      });
      config.addFonts({
        'Engagement': 'path-to-engagement-font-file',
        'Plaster': 'path-to-plaster-font-file',
      });
      canvas.add([iText]);
      final style = svgStyleText(canvas.toSVG());
      expect(style,
          "\n\t\t@font-face {\n\t\t\tfont-family: 'Plaster';\n\t\t\tsrc: url('path-to-plaster-font-file');\n\t\t}\n\t\t@font-face {\n\t\t\tfont-family: 'Engagement';\n\t\t\tsrc: url('path-to-engagement-font-file');\n\t\t}\n",
          reason: 'SVG style should contain font definitions');
    });

    test('toSVGWithFontsInGroups', () {
      final iText1 = IText('test foo bar-baz\nqux', {
        'styles': {
          0: {
            0: {'fill': '#112233'},
            2: {'stroke': '#223344', 'fontFamily': 'Lacquer'},
            3: {'backgroundColor': '#00FF00'},
          },
        },
        'fontFamily': 'Plaster',
      });
      final iText2 = IText('test foo bar-baz\nqux\n2', {
        'styles': {
          0: {
            0: {'fill': '#112233', 'fontFamily': 'Engagement'},
            2: {'stroke': '#223344'},
            3: {'backgroundColor': '#00FF00'},
          },
        },
        'fontFamily': 'Poppins',
      });
      config.addFonts({
        'Engagement': 'path-to-engagement-font-file',
        'Plaster': 'path-to-plaster-font-file',
        'Poppins': 'path-to-poppins-font-file',
        'Lacquer': 'path-to-lacquer-font-file',
      });
      final subGroup = Group([iText1]);
      final group = Group([subGroup, iText2]);
      canvas.add([group]);
      final style = svgStyleText(canvas.toSVG());
      expect(style,
          "\n\t\t@font-face {\n\t\t\tfont-family: 'Plaster';\n\t\t\tsrc: url('path-to-plaster-font-file');\n\t\t}\n\t\t@font-face {\n\t\t\tfont-family: 'Lacquer';\n\t\t\tsrc: url('path-to-lacquer-font-file');\n\t\t}\n\t\t@font-face {\n\t\t\tfont-family: 'Poppins';\n\t\t\tsrc: url('path-to-poppins-font-file');\n\t\t}\n\t\t@font-face {\n\t\t\tfont-family: 'Engagement';\n\t\t\tsrc: url('path-to-engagement-font-file');\n\t\t}\n",
          reason: 'SVG style should contain all font definitions');
    });

    test('space wrap attribute', () {
      final iText = IText('test foo bar-baz\nqux');
      iText.enterEditing();
      expect(iText.hiddenTextarea!.wrap, 'off',
          reason: 'HiddenTextarea needs wrap off attribute');
      iText.abortCursorAnimation();
    });

    test('_removeExtraneousStyles', () {
      final iText = IText('a\nqqo', {
        'styles': {
          for (var i = 0; i <= 4; i++)
            i: {
              0: {'fontSize': 4}
            },
        },
      });
      expect(
          iText.styles[3],
          equals({
            0: {'fontSize': 4}
          }),
          reason: 'style line 3 exists');
      expect(
          iText.styles[4],
          equals({
            0: {'fontSize': 4}
          }),
          reason: 'style line 4 exists');
      iText.$removeExtraneousStyles();
      expect(iText.styles[3], isNull, reason: 'style line 3 has been removed');
      expect(iText.styles[4], isNull, reason: 'style line 4 has been removed');
    });

    test('dispose', () {
      final iText = IText('a');
      bool cursorState() => [
            iText.getProperty('_currentTickState'),
            iText.getProperty('_currentTickCompleteState'),
          ].any((cursorAnimation) =>
              cursorAnimation is ValueAnimation && !cursorAnimation.isDone());

      iText.enterEditing();
      expect(cursorState(), isTrue, reason: 'should have been started');

      iText.dispose();
      expect(iText.isEditing, isFalse, reason: 'should have been aborted');
      expect(cursorState(), isFalse, reason: 'should have been aborted');
    });

    group('IText and retina scaling', () {
      setUpAll(() {
        config.configure({'devicePixelRatio': 2});
      });

      tearDownAll(() {
        config.restoreDefaults();
      });

      for (final enableRetinaScaling in [true, false]) {
        test(
            'hiddenTextarea does not move DOM, enableRetinaScaling $enableRetinaScaling',
            () {
          final iText = IText('a', {'fill': '#ffffff', 'fontSize': 50});
          final canvas2 = Canvas(null, {
            'width': 800,
            'height': 800,
            'renderOnAddRemove': false,
            'enableRetinaScaling': enableRetinaScaling,
          });
          addTearDown(canvas2.dispose);

          canvas2
              .setDimensions({'width': 100, 'height': 100}, {'cssOnly': true});
          canvas2.cancelRequestedRender();

          iText.setPositionByOrigin(Point(400, 400), 'left', 'top');

          canvas2.add([iText]);

          // TS: Object.defineProperty(upperCanvasEl, 'clientWidth' |
          // 'clientHeight', { get/set backed by `_clientWidth` }).
          void setClientSize(num value) {
            final object = globalContext['Object'] as JSObject;
            for (final prop in ['clientWidth', 'clientHeight']) {
              object.callMethod(
                  'defineProperty'.toJS,
                  canvas2.upperCanvasEl,
                  prop.toJS,
                  {
                    'value': value,
                    'writable': true,
                    'configurable': true,
                  }.jsify());
            }
          }

          setClientSize(100);

          iText.enterEditing();
          canvas2.cancelRequestedRender();

          expect(jsRoundInt(iText.hiddenTextarea!.style.top), 57,
              reason: 'top is scaled with CSS');
          expect(jsRoundInt(iText.hiddenTextarea!.style.left), 50,
              reason: 'left is scaled with CSS');

          iText.exitEditing();
          canvas2.cancelRequestedRender();

          setClientSize(200);

          iText.enterEditing();
          canvas2.cancelRequestedRender();

          expect(jsRoundInt(iText.hiddenTextarea!.style.top), 114,
              reason: 'top is scaled with CSS');
          expect(jsRoundInt(iText.hiddenTextarea!.style.left), 100,
              reason: 'left is scaled with CSS');

          iText.exitEditing();
          canvas2.cancelRequestedRender();
        });
      }
    });
  });

  // PORT extras: cases written during the port phase without an exact TS
  // counterpart; kept for coverage.
  group('PORT extras', () {
    test('legacy type getter', () {
      expect(IText('test').type, 'i-text');
    });

    test('_getCursorBoundaries', () {
      final iText = IText('test\nfoo');
      final b0 = iText.$getCursorBoundaries(0);
      expect(b0.left, -iText.width / 2);
      expect(b0.top, -iText.height / 2);
      expect(b0.leftOffset, 0);
      expect(b0.topOffset, 0);
      final b5 = iText.$getCursorBoundaries(5, true);
      expect(b5.topOffset, iText.getHeightOfLine(0));
      expect(b5.leftOffset, 0);
      final b2 = iText.$getCursorBoundaries(2, true);
      expect(b2.leftOffset, iText.$$charBounds[0]![2].left);
    });
  });
}

/// `Math.round(parseInt(value))`.
int jsRoundInt(String value) {
  final m = RegExp(r'^\s*[-+]?\d+').firstMatch(value);
  return m == null ? 0 : int.parse(m.group(0)!.trim());
}
