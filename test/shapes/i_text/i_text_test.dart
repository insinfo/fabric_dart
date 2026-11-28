// Port of fabric.js `src/shapes/IText/IText.test.ts`,
// `ITextBehavior.test.ts` and `ITextKeyBehavior.test.ts`
// (logic-oriented subset: style insertion/removal, selection, word/line
// boundaries, editing state, keyboard cursor movement, copy).
@TestOn('browser')
library;

import 'package:fabric_dart/src/config.dart';
import 'package:fabric_dart/src/env/index.dart';
import 'package:fabric_dart/src/shapes/i_text/i_text.dart';
import 'package:fabric_dart/src/shapes/text/text.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

Future<IText> _create() => IText.fromObject({
      'text': 'test',
      'fontSize': 25,
      'styles': [
        {'fill': 'red'},
        {'fill': 'yellow'},
        {'fill': 'blue'},
        {'fill': 'green'},
      ]
          .asMap()
          .entries
          .map((e) => {'style': e.value, 'start': e.key, 'end': e.key + 1})
          .toList(),
    });

web.KeyboardEvent _key({bool shiftKey = false, int keyCode = 0}) =>
    web.KeyboardEvent(
        'keydown', web.KeyboardEventInit(shiftKey: shiftKey, keyCode: keyCode));

Map<String, dynamic> _fill(String color) => {'fill': color};

void main() {
  tearDown(() {
    config.restoreDefaults();
  });

  group('text imperative changes', () {
    test('removeChars', () async {
      final iText = await _create();
      iText.removeChars(1, 3);
      expect(iText.text, 'tt');
      expect(
          iText.styles,
          equals({
            0: {0: _fill('red'), 1: _fill('green')}
          }));
      expect(iText.$text, equals(['t', 't']));
    });

    test('insertChars', () async {
      final iText = await _create();
      iText.insertChars('ab', null, 1);
      expect(iText.text, 'tabest');
      expect(
          iText.styles,
          equals({
            0: {
              0: _fill('red'),
              1: _fill('red'),
              2: _fill('red'),
              3: _fill('yellow'),
              4: _fill('blue'),
              5: _fill('green'),
            },
          }));
    });

    test('insertChars and removes chars', () async {
      final iText = await _create();
      iText.insertChars('ab', null, 1, 2);
      expect(iText.text, 'tabst');
      expect(
          iText.styles,
          equals({
            0: {
              0: _fill('red'),
              1: _fill('red'),
              2: _fill('red'),
              3: _fill('blue'),
              4: _fill('green'),
            },
          }));
    });

    test('insertChars and removes chars 2', () async {
      final iText = await _create();
      iText.insertChars('ab', null, 1, 4);
      expect(iText.text, 'tab');
      expect(
          iText.styles,
          equals({
            0: {0: _fill('red'), 1: _fill('red'), 2: _fill('red')},
          }));
    });

    test('insertChars handles new lines correctly', () async {
      final iText = await _create();
      iText.insertChars('ab\n\n', null, 1);
      expect(iText.text, 'tab\n\nest');
      expect(
          iText.styles,
          equals({
            0: {0: _fill('red'), 1: _fill('red'), 2: _fill('red')},
            1: {0: _fill('red')},
            2: {0: _fill('yellow'), 1: _fill('blue'), 2: _fill('green')},
          }));
      expect(
          iText.$textLines,
          equals([
            ['t', 'a', 'b'],
            <String>[],
            ['e', 's', 't']
          ]));
    });

    test('insertChars can accept some style for the new text', () async {
      final iText = await _create();
      iText.insertChars(
        'ab\n\na',
        [
          _fill('col1'),
          _fill('col2'),
          _fill('col3'),
          _fill('col4'),
          _fill('col5'),
        ],
        1,
      );
      expect(
          iText.styles,
          equals({
            0: {0: _fill('red'), 1: _fill('col1'), 2: _fill('col2')},
            1: {0: _fill('col4')},
            2: {
              0: _fill('col5'),
              1: _fill('yellow'),
              2: _fill('blue'),
              3: _fill('green'),
            },
          }));
    });

    test('insertChars and removeChars update the hidden textarea while editing',
        () {
      final iText = IText('hello');
      addTearDown(iText.dispose);
      iText.enterEditing();
      iText.selectionStart = iText.selectionEnd = 5;
      final textarea = iText.hiddenTextarea!;
      iText.insertChars('XZ', null, 5);
      expect(textarea.value, 'helloXZ');
      iText.removeChars(6);
      expect(textarea.value, 'helloX');
      expect(textarea.selectionStart, 5);
      expect(textarea.selectionEnd, 5);
      textarea.setRangeText('Y', 5, 5, 'end');
      textarea.dispatchEvent(web.InputEvent(
          'input', web.InputEventInit(inputType: 'insertText', data: 'Y')));
      expect(iText.text, 'helloYX');
    });

    test('missingNewlineOffset', () {
      final iText = IText('由石墨\n分裂的石墨分\n裂\n由石墨分裂由石墨分裂的石\n墨分裂');
      expect(iText.missingNewlineOffset(0), 1);
    });
  });

  group('IText', () {
    test('constructor / initial properties', () {
      final iText = IText('test');
      expect(iText, isA<IText>());
      expect(iText, isA<FabricText>());
      expect(iText.text, 'test');
      expect(IText.classType, 'IText');
      expect(iText.type, 'i-text'); // legacy lowercase getter
      expect(iText.styles, equals({}));
      expect(iText.selected, isFalse);
    });

    test('fromObject / toObject roundtrip', () async {
      final iText = IText('x', {'lineHeight': 1.3, 'left': 0, 'top': 0});
      final iText2 = await IText.fromObject(iText.toObject());
      expect(iText2, isA<IText>());
      expect(iText2.toObject(), equals(iText.toObject()));
    });

    test('lineHeight with single line', () {
      final text = IText('text with one line');
      text.lineHeight = 2;
      text.initDimensions();
      final height = text.height;
      text.lineHeight = 0.5;
      text.initDimensions();
      expect(text.height, height);
    });

    test('toObject', () {
      final iText = IText('test', {
        'styles': {
          0: {
            0: {'fill': 'red'},
            1: {'textDecoration': 'underline'},
          },
        },
      });
      expect(
          iText.toObject()['styles'],
          equals([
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
          ]));
    });

    test('setSelectionStart / setSelectionEnd', () {
      final iText = IText('test');
      expect(iText.selectionStart, 0);
      iText.setSelectionStart(3);
      expect(iText.selectionStart, 3);
      expect(iText.selectionEnd, 0);
      final iText2 = IText('test');
      iText2.setSelectionEnd(3);
      expect(iText2.selectionEnd, 3);
      expect(iText2.selectionStart, 0);
    });

    test('empty itext', () {
      final iText = IText('');
      expect(iText.width, iText.cursorWidth);
    });

    test('get2DCursorLocation', () {
      final iText = IText('test\nfoo\nbarbaz');
      var loc = iText.get2DCursorLocation();
      expect(loc.lineIndex, 0);
      expect(loc.charIndex, 0);
      iText.selectionStart = iText.selectionEnd = 3;
      loc = iText.get2DCursorLocation();
      expect(loc.lineIndex, 0);
      expect(loc.charIndex, 3);
      iText.selectionStart = iText.selectionEnd = 7;
      loc = iText.get2DCursorLocation();
      expect(loc.lineIndex, 1);
      expect(loc.charIndex, 2);
      iText.selectionStart = iText.selectionEnd = 14;
      loc = iText.get2DCursorLocation();
      expect(loc.lineIndex, 2);
      expect(loc.charIndex, 5);
    });

    test('isEmptyStyles', () {
      expect(IText('test').isEmptyStyles(), isTrue);
      expect(
          IText('test', {
            'styles': {
              0: {0: {}},
              1: {0: {}, 1: {}},
            },
          }).isEmptyStyles(),
          isTrue);
      expect(
          IText('test', {
            'styles': {
              0: {0: {}},
              1: {
                0: {'fill': 'red'},
                1: {}
              },
            },
          }).isEmptyStyles(),
          isFalse);
    });

    test('selectAll', () {
      final iText = IText('test');
      iText.selectAll();
      expect(iText.selectionStart, 0);
      expect(iText.selectionEnd, 4);
      iText.selectionStart = 1;
      iText.selectionEnd = 2;
      expect(identical(iText.selectAll(), iText), isTrue);
      expect(iText.selectionStart, 0);
      expect(iText.selectionEnd, 4);
    });

    test('getSelectedText', () {
      final iText = IText('test\nfoobarbaz');
      iText.selectionStart = 1;
      iText.selectionEnd = 10;
      expect(iText.getSelectedText(), 'est\nfooba');
      iText.selectionStart = iText.selectionEnd = 3;
      expect(iText.getSelectedText(), '');
    });

    test('enterEditing, exitEditing', () {
      final iText = IText('test');
      expect(iText.isEditing, isFalse);
      iText.enterEditing();
      expect(iText.isEditing, isTrue);
      expect(iText.hiddenTextarea, isNotNull);
      expect(iText.hiddenTextarea!.wrap, 'off');
      iText.exitEditing();
      expect(iText.isEditing, isFalse);
      expect(iText.hiddenTextarea, isNull);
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
        'defaultCursor': null,
        'moveCursor': null,
      };
      iText.enterEditing();
      expect(iText.$savedProps, equals(savedProps));
      expect(iText.selectable, isFalse);
      expect(iText.hasControls, isFalse);
      expect(iText.lockMovementX, isTrue);
      expect(iText.$savedProps!['lockMovementX'], isFalse);

      iText.set({'hasControls': true, 'lockMovementX': true});
      expect(iText.hasControls, isFalse);
      expect(iText.$savedProps!['lockMovementX'], isTrue);

      iText.exitEditing();
      expect(iText.$savedProps, isNull);
      iText.abortCursorAnimation();
      expect(iText.selectable, isTrue);
      expect(iText.hasControls, isTrue);
      expect(iText.lockMovementX, isTrue);

      iText.selectable = false;
      iText.enterEditing();
      iText.exitEditing();
      expect(iText.selectable, isFalse);
      iText.abortCursorAnimation();
    });

    test('event firing', () {
      final iText = IText('test');
      var enter = 0, exit = 0, modify = 0;
      iText.on('editing:entered', (_) => enter++);
      iText.on('editing:exited', (_) => exit++);
      iText.on('modified', (_) => modify++);

      iText.enterEditing();
      expect([enter, exit, modify], equals([1, 0, 0]));
      iText.exitEditing();
      expect([enter, exit, modify], equals([1, 1, 0]));
      iText.enterEditing();
      expect([enter, exit, modify], equals([2, 1, 0]));
      iText.text = 'Test+';
      iText.exitEditing();
      expect([enter, exit, modify], equals([2, 2, 1]));
      iText.abortCursorAnimation();
    });

    test('insertNewlineStyleObject', () {
      final iText = IText('test\n2');
      iText.insertNewlineStyleObject(0, 4, 1);
      expect(iText.styles, equals({}));
      iText.styles = {
        1: {0: _fill('blue')}
      };
      iText.insertNewlineStyleObject(0, 4, 1);
      expect(
          iText.styles,
          equals({
            2: {0: _fill('blue')}
          }));
    });

    test('insertNewlineStyleObject with existing style', () {
      final iText = IText('test\n2');
      iText.styles = {
        0: {3: _fill('red')},
        1: {0: _fill('blue')},
      };
      iText.insertNewlineStyleObject(0, 4, 3);
      expect(iText.styles[4], equals({0: _fill('blue')}));
      expect(iText.styles[3], equals({0: _fill('red')}));
      expect(iText.styles[2], equals({0: _fill('red')}));
      expect(iText.styles[1], equals({0: _fill('red')}));
    });

    test('shiftLineStyles', () {
      final line = {for (var i = 0; i < 4; i++) i: _fill('red')};
      final iText = IText('test\ntest\ntest', {
        'styles': {1: line},
      });
      iText.shiftLineStyles(0, 1);
      expect(iText.styles, equals({2: line}));
      iText.shiftLineStyles(0, -1);
      expect(iText.styles, equals({1: line}));
    });

    test('selectWord', () {
      final iText = IText('test foo bar-baz\n\nqux');
      iText.selectWord(1);
      expect([iText.selectionStart, iText.selectionEnd], equals([0, 4]));
      iText.selectWord(7);
      expect([iText.selectionStart, iText.selectionEnd], equals([5, 8]));
      iText.selectWord(17);
      expect([iText.selectionStart, iText.selectionEnd], equals([17, 17]));
    });

    test('selectLine', () {
      final iText = IText('test foo bar-baz\nqux');
      iText.selectLine(6);
      expect([iText.selectionStart, iText.selectionEnd], equals([0, 16]));
      iText.selectLine(18);
      expect([iText.selectionStart, iText.selectionEnd], equals([17, 20]));
    });

    test('findWordBoundaryLeft / Right', () {
      final iText = IText('test foo bar-baz\nqux');
      expect(iText.findWordBoundaryLeft(3), 0);
      expect(iText.findWordBoundaryLeft(20), 17);
      expect(iText.findWordBoundaryLeft(6), 5);
      expect(iText.findWordBoundaryLeft(11), 9);
      expect(iText.findWordBoundaryRight(3), 4);
      expect(iText.findWordBoundaryRight(17), 20);
      expect(iText.findWordBoundaryRight(6), 8);
      expect(iText.findWordBoundaryRight(11), 16);
    });

    test('findLineBoundaryLeft / Right', () {
      final iText = IText('test foo bar-baz\nqux');
      expect(iText.findLineBoundaryLeft(3), 0);
      expect(iText.findLineBoundaryLeft(20), 17);
      expect(iText.findLineBoundaryRight(3), 16);
      expect(iText.findLineBoundaryRight(17), 20);
    });

    test('getSelectionStyles with no arguments', () {
      final iText = IText('test foo bar-baz\nqux', {
        'styles': {
          0: {
            0: {'textDecoration': 'underline'},
            2: {'textDecoration': 'overline'},
            4: {'textBackgroundColor': '#ffc'},
          },
          1: {0: _fill('red'), 1: _fill('green'), 2: _fill('blue')},
        },
      });
      iText.selectionStart = 0;
      iText.selectionEnd = 0;
      expect(iText.getSelectionStyles(), equals([]));
      iText.selectionStart = 2;
      iText.selectionEnd = 3;
      expect(
          iText.getSelectionStyles(),
          equals([
            {'textDecoration': 'overline'}
          ]));
      iText.selectionStart = 17;
      iText.selectionEnd = 18;
      expect(iText.getSelectionStyles(), equals([_fill('red')]));
      expect(
          iText.getSelectionStyles(0, 2),
          equals([
            {'textDecoration': 'underline'},
            {}
          ]));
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
      expect(iText.styles[0]![0], equals({'fill': '#112233'}));
      iText.selectionEnd = 0;
      iText.selectionEnd = 1;
      iText.setSelectionStyles({'fill': 'red', 'stroke': 'yellow'});
      expect(iText.styles[0]![0], equals({'fill': 'red', 'stroke': 'yellow'}));
      iText.selectionStart = 2;
      iText.selectionEnd = 3;
      iText.setSelectionStyles({'fill': '#998877', 'stroke': 'yellow'});
      expect(
          iText.styles[0]![2], equals({'fill': '#998877', 'stroke': 'yellow'}));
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
      expect(iText.getCurrentCharFontSize(), 20);
      iText.selectionStart = 1;
      expect(iText.getCurrentCharFontSize(), 20);
      iText.selectionStart = 2;
      expect(iText.getCurrentCharFontSize(), 60);
      iText.selectionStart = 3;
      expect(iText.getCurrentCharFontSize(), 40);
    });

    test('getCurrentCharColor', () {
      final iText = IText('test foo bar-baz\nqux', {
        'styles': {
          0: {0: _fill('red'), 1: _fill('green')},
        },
        'fill': '#333',
      });
      iText.selectionStart = 0;
      expect(iText.getCurrentCharColor(), 'red');
      iText.selectionStart = 1;
      expect(iText.getCurrentCharColor(), 'red');
      iText.selectionStart = 2;
      expect(iText.getCurrentCharColor(), 'green');
      iText.selectionStart = 3;
      expect(iText.getCurrentCharColor(), '#333');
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
          }));
      expect(
          iText.styles[4],
          equals({
            0: {'fontSize': 4}
          }));
      iText.$removeExtraneousStyles();
      expect(iText.styles[3], isNull);
      expect(iText.styles[4], isNull);
    });

    test('dispose', () {
      final iText = IText('a');
      iText.enterEditing();
      expect(iText.isEditing, isTrue);
      iText.dispose();
      expect(iText.isEditing, isFalse);
      expect(iText.hiddenTextarea, isNull);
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

  group('IText move cursor', () {
    late IText iText;
    var selectionChanged = 0;
    setUp(() {
      selectionChanged = 0;
      iText = IText('test need some word\nsecond line');
      iText.on('selection:changed', (_) => selectionChanged++);
    });
    tearDown(() {
      iText.dispose();
    });

    test('updateFromTextArea recalculates dimensions', () {
      iText.enterEditing();
      expect(iText.width, lessThan(400));
      iText.hiddenTextarea!.value =
          'more more more more text ${iText.hiddenTextarea!.value}';
      iText.updateFromTextArea();
      expect(iText.width, greaterThan(700));
    });

    test('enterEditing and onInput', () {
      iText.enterEditing();
      expect(iText.text.contains('__UNIQUE_TEXT_'), isFalse);
      iText.hiddenTextarea!.value =
          '__UNIQUE_TEXT_${iText.hiddenTextarea!.value}';
      iText.hiddenTextarea!.dispatchEvent(web.InputEvent(
          'input',
          web.InputEventInit(
              inputType: 'insertText',
              data: '__UNIQUE_TEXT_',
              composed: true)));
      expect(iText.text.contains('__UNIQUE_TEXT_'), isTrue);
    });

    test('selectAll / selectWord / selectLine', () {
      iText.selectAll();
      expect(selectionChanged, 1);
      expect([iText.selectionStart, iText.selectionEnd], equals([0, 31]));
      iText.selectionStart = iText.selectionEnd = 2;
      iText.selectWord();
      expect(selectionChanged, 2);
      expect([iText.selectionStart, iText.selectionEnd], equals([0, 4]));
      iText.selectionStart = iText.selectionEnd = 2;
      iText.selectLine();
      expect(selectionChanged, 3);
      expect([iText.selectionStart, iText.selectionEnd], equals([0, 19]));
    });

    test('moveCursorLeft / Right', () {
      iText.selectionStart = iText.selectionEnd = 2;
      iText.moveCursorLeft(_key());
      expect(selectionChanged, 1);
      expect([iText.selectionStart, iText.selectionEnd], equals([1, 1]));
      iText.moveCursorRight(_key());
      iText.moveCursorRight(_key());
      expect(selectionChanged, 3);
      expect([iText.selectionStart, iText.selectionEnd], equals([3, 3]));
    });

    test('moveCursorDown / Up', () {
      iText.selectionStart = iText.selectionEnd = 2;
      iText.moveCursorDown(_key());
      expect(selectionChanged, 1);
      expect(iText.selectionStart, greaterThanOrEqualTo(20));
      expect(iText.selectionStart, iText.selectionEnd);
      iText.moveCursorUp(_key());
      expect(selectionChanged, 2);
      expect(iText.selectionStart, lessThan(20));
    });

    test('moveCursorLeft or up with no change', () {
      iText.selectionStart = iText.selectionEnd = 0;
      iText.moveCursorLeft(_key());
      iText.moveCursorUp(_key());
      expect(selectionChanged, 0);
      expect([iText.selectionStart, iText.selectionEnd], equals([0, 0]));
    });

    test('moveCursorRight or down with no change', () {
      iText.selectionStart = iText.selectionEnd = 31;
      iText.moveCursorRight(_key());
      iText.moveCursorDown(_key());
      expect(selectionChanged, 0);
      expect([iText.selectionStart, iText.selectionEnd], equals([31, 31]));
    });

    test('moveCursorRight / Left from multi selection to cursor selection', () {
      iText.selectionStart = 2;
      iText.selectionEnd = 4;
      iText.moveCursorRight(_key());
      expect([iText.selectionStart, iText.selectionEnd], equals([4, 4]));
      iText.selectionStart = 2;
      iText.selectionEnd = 4;
      iText.moveCursorLeft(_key());
      expect([iText.selectionStart, iText.selectionEnd], equals([2, 2]));
    });

    test('moveCursor at start with shift', () {
      iText.selectionStart = iText.selectionEnd = 1;
      iText.moveCursorLeft(_key(shiftKey: true));
      expect([iText.selectionStart, iText.selectionEnd], equals([0, 1]));
      iText.moveCursorLeft(_key(shiftKey: true));
      expect([iText.selectionStart, iText.selectionEnd], equals([0, 1]));
      iText.moveCursorRight(_key(shiftKey: true));
      expect([iText.selectionStart, iText.selectionEnd], equals([1, 1]));
    });

    test('moveCursor at end with shift', () {
      iText.selectionStart = iText.selectionEnd = 30;
      iText.moveCursorRight(_key(shiftKey: true));
      expect([iText.selectionStart, iText.selectionEnd], equals([30, 31]));
      iText.moveCursorRight(_key(shiftKey: true));
      expect([iText.selectionStart, iText.selectionEnd], equals([30, 31]));
      iText.moveCursorLeft(_key(shiftKey: true));
      expect([iText.selectionStart, iText.selectionEnd], equals([30, 30]));
    });

    test('keydown calls key maps', () {
      var called = '';
      iText.keysMap = {
        37: 'customLeft',
      };
      iText.set('customLeft', (web.KeyboardEvent e) => called = 'left');
      iText.enterEditing();
      iText.onKeyDown(_key(keyCode: 37));
      expect(called, 'left');
      iText.exitEditing();
    });

    test('copy', () {
      final env = getEnv();
      iText.selectionStart = 0;
      iText.selectionEnd = 2;
      iText.styles = {
        0: {0: _fill('red'), 1: _fill('blue')}
      };
      iText.copy();
      expect(env.copyPasteData.copiedText, 'te');
      expect(env.copyPasteData.copiedTextStyle![0]['fill'], 'red');
      expect(env.copyPasteData.copiedTextStyle![1]['fill'], 'blue');
    });

    test('copy with config.disableStyleCopyPaste', () {
      final env = getEnv();
      config.configure({'disableStyleCopyPaste': true});
      iText.selectionStart = 0;
      iText.selectionEnd = 2;
      iText.copy();
      expect(env.copyPasteData.copiedText, 'te');
      expect(env.copyPasteData.copiedTextStyle, isNull);
    });
  });
}
