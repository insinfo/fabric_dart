// Port of fabric.js `src/shapes/IText/ITextKeyBehavior.test.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/config.dart';
import 'package:fabric_dart/src/env/index.dart';
import 'package:fabric_dart/src/shapes/i_text/i_text.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

web.KeyboardEvent _keyboardEvent(
        {bool shiftKey = false, bool ctrlKey = false, int keyCode = 0}) =>
    web.KeyboardEvent(
        'keydown',
        web.KeyboardEventInit(
            shiftKey: shiftKey, ctrlKey: ctrlKey, keyCode: keyCode));

final web.KeyboardEvent keybEventShiftFalse = _keyboardEvent(shiftKey: false);
final web.KeyboardEvent keybEventShiftTrue = _keyboardEvent(shiftKey: true);

/// TS: `iText.initDelayedCursor = vi.fn()` and `vi.spyOn(iText, '_tick')`.
class _MockedIText extends IText {
  _MockedIText(super.text);

  /// Recorded `restart` arguments of `initDelayedCursor` (mocked out).
  final List<bool> initDelayedCalls = [];

  /// Recorded `delay` arguments of `_tick` (spied, calls through).
  final List<double?> tickCalls = [];

  @override
  void initDelayedCursor([bool restart = false]) {
    initDelayedCalls.add(restart);
  }

  @override
  void $tick([double? delay]) {
    tickCalls.add(delay);
    super.$tick(delay);
  }
}

/// TS `class TestIText extends IText { __test_default() ... }`: Dart resolves
/// key map entries through [IText.callKeyMapMethod].
class _TestIText extends IText {
  _TestIText(super.text, this.fired, [super.options]);

  final List<String> fired;

  @override
  void callKeyMapMethod(String name, web.KeyboardEvent e) {
    switch (name) {
      case '__test_default':
        fired.add('default');
        break;
      case '__test_rtl':
        fired.add('rtl');
        break;
      case '__test_ctrl':
        fired.add('ctrl');
        break;
      default:
        super.callKeyMapMethod(name, e);
    }
  }
}

void main() {
  group('IText move cursor', () {
    late _MockedIText iText;

    group('selection changes', () {
      var selectionMock = 0;

      // `toBeCalledWith()` on the mock: called with no argument (restart
      // defaults to false).
      bool initDelayedCalledWithNoArgs() =>
          iText.initDelayedCalls.contains(false);

      setUp(() {
        iText = _MockedIText('test need some word\nsecond line');
        iText.on('selection:changed', (_) => selectionMock++);
      });

      tearDown(() {
        iText.dispose();
        selectionMock = 0;
      });

      test('enterEditing does not use delayedCursor', () {
        iText.enterEditing();
        // enter editing will set the cursor and set selection to 1
        expect(selectionMock, 1);
        expect(iText.tickCalls, contains(null));
        expect(iText.initDelayedCalls, isEmpty);
      });

      test('enterEditing and onInput', () {
        iText.enterEditing();
        expect(iText.text.contains('__UNIQUE_TEXT_'), isFalse);
        final event = web.InputEvent(
            'input',
            web.InputEventInit(
                inputType: 'insertText',
                data: '__UNIQUE_TEXT_',
                composed: true));
        // manually crafted events have `isTrusted` as false so they won't interact with the html element
        iText.hiddenTextarea!.value =
            '__UNIQUE_TEXT_${iText.hiddenTextarea!.value}';
        iText.hiddenTextarea!.dispatchEvent(event);
        expect(iText.text.contains('__UNIQUE_TEXT_'), isTrue);
      });

      for (final row in const [
        // [anchorX, textAlign, direction]
        ['left', 'left', 'ltr'],
        ['right', 'right', 'ltr'],
        ['left', 'justify', 'ltr'],
        ['right', 'justify', 'rtl'],
      ]) {
        final anchorX = row[0], textAlign = row[1], direction = row[2];
        test(
            'getPositionByOrigin ($anchorX, top) unchanged after input for textAlign=$textAlign dir=$direction',
            () {
          final iText = IText('', {'fontSize': 20});
          iText.textAlign = textAlign;
          iText.direction = direction;
          iText.enterEditing();

          final before = iText.getPositionByOrigin(anchorX, 'top');
          final beforeWidth = iText.width;
          final event = web.InputEvent(
              'input',
              web.InputEventInit(
                  inputType: 'insertText',
                  data: '__UNIQUE_TEXT_',
                  composed: true));
          // manually crafted events have `isTrusted` as false so they won't interact with the html element
          iText.hiddenTextarea!.value =
              '__UNIQUE_TEXT_${iText.hiddenTextarea!.value}';
          iText.hiddenTextarea!.dispatchEvent(event);

          final after = iText.getPositionByOrigin(anchorX, 'top');

          // toEqual: structural comparison of the points
          expect([after.x, after.y], equals([before.x, before.y]));
          expect(iText.width, isNot(beforeWidth));
          iText.exitEditing();
          iText.dispose();
        });
      }

      test('updateFromTextArea calls setDimensions', () {
        iText.enterEditing();
        expect(iText.width, lessThan(400)); // 'iText is less than 400px'
        iText.hiddenTextarea!.value =
            'more more more more text ${iText.hiddenTextarea!.value}';
        iText.updateFromTextArea();
        expect(iText.width, greaterThan(700)); // 'iText is now more than 700px'
        expect(
            initDelayedCalledWithNoArgs(), isTrue); // restart curso animation
      });

      test('selectAll', () {
        iText.selectAll();
        expect(selectionMock, 1); // 'should fire once on selectAll';
        expect(iText.selectionStart, 0); // 'should start from 0';
        expect(iText.selectionEnd, 31); // 'should end at end of text';
        expect(iText.initDelayedCalls, isEmpty); // no cursor animation changes
      });

      test('selectWord', () {
        iText.selectionStart = 2;
        iText.selectionEnd = 2;
        iText.selectWord();
        expect(selectionMock, 1); // 'should fire once on selectWord
        expect(iText.selectionStart, 0); // ' 'should start at word start');
        expect(iText.selectionEnd, 4); // ' 'should end at word end');
        expect(iText.initDelayedCalls, isEmpty); // no cursor animation changes
      });

      test('selectLine', () {
        iText.selectionStart = 2;
        iText.selectionEnd = 2;
        iText.selectLine();
        expect(selectionMock, 1); // 'should fire once on selectLine');
        expect(iText.selectionStart, 0); // 'should start at line start');
        expect(iText.selectionEnd, 19); // 'should end at line end');
        expect(iText.initDelayedCalls, isEmpty); // no cursor animation changes
      });

      test('moveCursorLeft', () {
        iText.selectionStart = 2;
        iText.selectionEnd = 2;
        iText.moveCursorLeft(keybEventShiftFalse);
        expect(selectionMock, 1); //  'should fire once on moveCursorLeft');
        expect(iText.selectionStart, 1); //  'should be 1 less than 2');
        expect(iText.selectionEnd, 1); //  'should be 1 less than 2');
        expect(initDelayedCalledWithNoArgs(),
            isTrue); // moving cursor with keyboard restart cursor animation
      });

      test('moveCursorRight', () {
        iText.selectionStart = 2;
        iText.selectionEnd = 2;
        iText.moveCursorRight(keybEventShiftFalse);
        expect(selectionMock, 1); //  'should fire once on moveCursorLeft');
        expect(iText.selectionStart, 3); //  'should be 1 more than 2');
        expect(iText.selectionEnd, 3); //  'should be 1 more than 2');
        expect(initDelayedCalledWithNoArgs(),
            isTrue); // moving cursor with keyboard restart cursor animation
      });

      test('moveCursorDown', () {
        iText.selectionStart = 2;
        iText.selectionEnd = 2;
        iText.moveCursorDown(keybEventShiftFalse);
        expect(selectionMock, 1); // 'should fire once on moveCursorDown');
        expect(iText.selectionStart, 22); // 'should be on second line');
        expect(iText.selectionEnd, 22); // 'should be on second line');
        expect(initDelayedCalledWithNoArgs(), isTrue);
        iText.initDelayedCalls.clear();
        iText.moveCursorDown(keybEventShiftFalse);
        expect(selectionMock, 2); // 'should fire once on moveCursorDown');
        expect(iText.selectionStart, 31); // 'should be at end of text');
        expect(iText.selectionEnd, 31); // 'should be at end of text');
        expect(initDelayedCalledWithNoArgs(), isTrue);
      });

      test('moveCursorUp', () {
        iText.selectionStart = 22;
        iText.selectionEnd = 22;
        iText.moveCursorUp(keybEventShiftFalse);
        expect(selectionMock, 1); // should fire once on moveCursorUp');
        expect(iText.selectionStart, 2); // should be back to first line');
        expect(iText.selectionEnd, 2); // should be back on first line');
        expect(initDelayedCalledWithNoArgs(), isTrue);
        iText.initDelayedCalls.clear();
        iText.moveCursorUp(keybEventShiftFalse);
        expect(selectionMock, 2); // should fire once on moveCursorUp');
        expect(iText.selectionStart, 0); // should be back to first line');
        expect(iText.selectionEnd, 0); // should be back on first line');
        expect(initDelayedCalledWithNoArgs(), isTrue);
      });

      test('moveCursorLeft or up with no change', () {
        iText.selectionStart = 0;
        iText.selectionEnd = 0;
        iText.moveCursorLeft(keybEventShiftFalse);
        expect(selectionMock, 0); // should not fire with no change');
        expect(iText.selectionStart, 0); // should not move');
        expect(iText.selectionEnd, 0); // should not move');
        expect(iText.initDelayedCalls, isEmpty);
        iText.moveCursorUp(keybEventShiftFalse);
        expect(selectionMock, 0); // should not fire with no change');
        expect(iText.selectionStart, 0); // should not move');
        expect(iText.selectionEnd, 0); // should not move');
        expect(iText.initDelayedCalls, isEmpty);
      });

      test('moveCursorRight or down with not change', () {
        iText.selectionStart = 31;
        iText.selectionEnd = 31;
        iText.moveCursorRight(keybEventShiftFalse);
        expect(selectionMock, 0); // should not fire with no change');
        expect(iText.selectionStart, 31); // should not move');
        expect(iText.selectionEnd, 31); // should not move');
        expect(iText.initDelayedCalls, isEmpty);
        iText.moveCursorDown(keybEventShiftFalse);
        expect(selectionMock, 0); // should not fire with no change');
        expect(iText.selectionStart, 31); // should not move');
        expect(iText.selectionEnd, 31); // should not move');
        expect(iText.initDelayedCalls, isEmpty);
      });

      test('moveCursorUp from multi selection to cursor selection', () {
        iText.selectionStart = 28;
        iText.selectionEnd = 31;
        iText.moveCursorUp(keybEventShiftFalse);
        expect(selectionMock, 1); // should fire');
        expect(iText.selectionStart, 9); // should move to upper line start');
        expect(iText.selectionEnd, 9); // should move to upper line end');
        expect(initDelayedCalledWithNoArgs(), isTrue);
      });

      test('moveCursorDown from multi selection to cursor selection', () {
        iText.selectionStart = 1;
        iText.selectionEnd = 4;
        iText.moveCursorDown(keybEventShiftFalse);
        expect(selectionMock, 1); // should fire');
        expect(iText.selectionStart, 24); // should move to down line');
        expect(iText.selectionEnd, 24); // should move to down line');
        expect(initDelayedCalledWithNoArgs(), isTrue);
      });

      test('moveCursorRight from multi selection to cursor selection', () {
        iText.selectionStart = 1;
        iText.selectionEnd = 4;
        iText.moveCursorRight(keybEventShiftFalse);
        expect(selectionMock, 1); // should fire');
        expect(iText.selectionStart, 4); // should move to right by 1');
        expect(iText.selectionEnd, 4); // should move to right by 1');
        expect(initDelayedCalledWithNoArgs(), isTrue);
      });

      test('moveCursorLeft from multi selection to cursor selection', () {
        iText.selectionStart = 28;
        iText.selectionEnd = 31;
        iText.moveCursorLeft(keybEventShiftFalse);
        expect(selectionMock, 1); // should fire');
        expect(iText.selectionStart, 28); // should move to selection Start');
        expect(iText.selectionEnd, 28); // should move to selection Start');
        expect(initDelayedCalledWithNoArgs(), isTrue);
      });

      test('moveCursor at start with shift', () {
        iText.selectionStart = 1;
        iText.selectionEnd = 1;
        iText.moveCursorLeft(keybEventShiftTrue);
        expect(selectionMock, 1);
        expect(initDelayedCalledWithNoArgs(),
            isTrue); // will start the animation and then abort it
        iText.initDelayedCalls.clear();
        iText.moveCursorLeft(keybEventShiftTrue); // do it again
        expect(selectionMock, 1); // should not fire with no change');
        expect(iText.selectionStart, 0); // should not move');
        expect(iText.selectionEnd, 1); // should not move');
        expect(iText.initDelayedCalls, isEmpty);
        iText.moveCursorUp(keybEventShiftTrue);
        expect(selectionMock, 1); // should not fire with no change');
        expect(iText.selectionStart, 0); // should not move');
        expect(iText.selectionEnd, 1); // should not move');
        expect(iText.initDelayedCalls, isEmpty);
        iText.moveCursorRight(keybEventShiftTrue);
        expect(
            selectionMock, 2); // this time it changes back to single selection;
        expect(iText.selectionStart, 1); // should not move');
        expect(iText.selectionEnd, 1); // should not move');
        expect(initDelayedCalledWithNoArgs(), isTrue);
      });

      test('moveCursor at end with shift', () {
        iText.selectionStart = 30;
        iText.selectionEnd = 30;
        iText.moveCursorRight(keybEventShiftTrue);
        expect(selectionMock, 1);
        expect(iText.selectionStart, 30); // multi selection now;
        expect(iText.selectionEnd, 31); // multi selection now;
        expect(initDelayedCalledWithNoArgs(),
            isTrue); // will start the animation and then abort it
        iText.initDelayedCalls.clear();
        iText.moveCursorRight(keybEventShiftTrue);
        expect(selectionMock, 1); // should fire with no change
        expect(iText.selectionStart, 30); // should not move');
        expect(iText.selectionEnd, 31); // should not move');
        expect(iText.initDelayedCalls, isEmpty);
        iText.moveCursorDown(keybEventShiftTrue);
        expect(selectionMock, 1); // should fire with no change
        expect(iText.selectionStart, 30); // should not move');
        expect(iText.selectionEnd, 31); // should not move');
        expect(iText.initDelayedCalls, isEmpty);
        iText.moveCursorLeft(keybEventShiftTrue);
        expect(selectionMock, 2); // now it changed back to 2
        expect(iText.selectionStart, 30); // should not move');
        expect(iText.selectionEnd, 30); // should not move');
        expect(initDelayedCalledWithNoArgs(), isTrue);
      });
    });

    test('keydown calls key maps', () {
      final event = _keyboardEvent(ctrlKey: false, keyCode: 0);
      final fired = <String>[];
      final iText = _TestIText('test', fired, {
        'fontSize': 25,
        'styles': {
          0: {
            0: {'fill': 'red'},
            1: {'fill': 'blue'},
          },
        },
      });
      iText.isEditing = true;
      iText.keysMap = {0: '__test_default'};
      iText.keysMapRtl = {0: '__test_rtl'};
      iText.ctrlKeysMapDown = {1: '__test_ctrl'};
      iText.onKeyDown(event);
      expect(fired, equals(['default']));
      iText.direction = 'rtl';
      iText.onKeyDown(event);
      expect(fired, equals(['default', 'rtl']));
      iText.onKeyDown(_keyboardEvent(ctrlKey: true, keyCode: 1));
      expect(fired, equals(['default', 'rtl', 'ctrl']));
    });

    test('copy', () {
      final copyPasteData = getEnv().copyPasteData;
      final iText = IText('test', {
        'fontSize': 25,
        'styles': {
          0: {
            0: {'fill': 'red'},
            1: {'fill': 'blue'},
          },
        },
      });
      iText.selectionStart = 0;
      iText.selectionEnd = 2;
      iText.copy();
      expect(copyPasteData.copiedText, 'te'); // it copied first 2 characters');
      expect(copyPasteData.copiedTextStyle![0]['fill'],
          equals(iText.styles[0]![0]!['fill'])); // 'style is cloned'
      expect(copyPasteData.copiedTextStyle![1]['fill'],
          iText.styles[0]![1]!['fill']); // 'style is referenced'
      expect(iText.styles[0]![1]!['fontSize'],
          isNull); // style had not fontSize');
      expect(copyPasteData.copiedTextStyle![1]['fontSize'],
          25); // style took fontSize from text element'
    });

    test('copy with fabric.config.disableStyleCopyPaste', () {
      final copyPasteData = getEnv().copyPasteData;
      final iText = IText('test', {
        'fontSize': 25,
        'styles': {
          0: {
            0: {'fill': 'red'},
            1: {'fill': 'blue'},
          },
        },
      });
      iText.selectionStart = 0;
      iText.selectionEnd = 2;
      config.configure({'disableStyleCopyPaste': true});
      iText.copy();
      expect(copyPasteData.copiedText, 'te'); // it copied first 2 characters
      expect(copyPasteData.copiedTextStyle, isNull); // style is not cloned
      config.configure({'disableStyleCopyPaste': false});
    });
  });
}
