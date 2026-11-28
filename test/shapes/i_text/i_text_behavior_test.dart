// Port of fabric.js `src/shapes/IText/ITextBehavior.test.ts`
// (+ `__snapshots__/ITextBehavior.test.ts.snap`).
@TestOn('browser')
library;

import 'package:fabric_dart/src/canvas/canvas.dart';
import 'package:fabric_dart/src/observable.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/shapes/i_text/i_text.dart';
import 'package:fabric_dart/src/util/animation/animate.dart' as anim;
import 'package:fabric_dart/src/util/animation/easing.dart';
import 'package:fabric_dart/src/util/animation/value_animation.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

import '../../support/fake_timers.dart';
import '../../support/matchers.dart';

/// TS `matchTextStateSnapshot(text)`: compares the text state (rounded) and
/// the `includeDefaultValues: false` object snapshot with the `.snap` values
/// `<name> 1` and `<name> 2`.
void matchTextStateSnapshot(IText text, String name, [int index = 1]) {
  final state = cloneDeepWith({
    'styles': text.styles,
    'text': text.$text,
    'lines': text.$textLines,
    'charBounds': [
      for (final line in text.$$charBounds)
        [for (final b in line ?? const []) b.toMap()],
    ],
  }, roundNumbersCustomiser);
  expect(state, equals(_snapshots['$name $index']),
      reason: 'text state snapshot');
  final restore = text.includeDefaultValues;
  text.includeDefaultValues = false;
  final serialized = text.toObject();
  text.includeDefaultValues = restore;
  expect(objectSnapshot(serialized), equals(_snapshots['$name ${index + 1}']),
      reason: 'object snapshot');
}

Future<IText> create() => IText.fromObject({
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

/// TS `vi.spyOn(ValueAnimation.prototype, 'calculate')`: Dart cannot patch
/// the prototype, so the cursor animations of this subclass are created with
/// a default easing wrapper that records every value `calculate` produces
/// (`ValueAnimation.calculate` returns the easing output as `value`).
class _RecordingIText extends IText {
  _RecordingIText(super.text, [super.options]);

  static List<String> currentAnimation = [];

  @override
  ValueAnimation $animateCursor({
    required double toValue,
    required double duration,
    double? delay,
    void Function(
            dynamic value, dynamic valueProgress, dynamic durationProgress)?
        onComplete,
  }) {
    return anim.animate(<String, dynamic>{
      'startValue': $currentCursorOpacity,
      'endValue': toValue,
      'duration': duration,
      'delay': delay,
      'onComplete': onComplete,
      'easing': (double t, double b, double c, double d) {
        final value = defaultEasing(t, b, c, d);
        currentAnimation.add(value.toStringAsFixed(3));
        return value;
      },
      'abort':
          (dynamic value, dynamic valueProgress, dynamic durationProgress) =>
              canvas == null || selectionStart != selectionEnd,
      'onChange':
          (dynamic value, dynamic valueProgress, dynamic durationProgress) {
        $currentCursorOpacity = (value as num).toDouble();
        renderCursorOrSelection();
      },
    }) as ValueAnimation;
  }
}

/// TS `vi.spyOn(iText, '_tick').mockImplementation(_tickMock)`.
class _TickSpyIText extends IText {
  _TickSpyIText(super.text);

  final List<double?> tickCalls = [];

  @override
  void $tick([double? delay]) {
    tickCalls.add(delay);
  }
}

void main() {
  group('text imperative changes', () {
    test('removeChars', () async {
      final iText = await create();
      iText.removeChars(1, 3);
      expect(iText.text, 'tt');
      matchTextStateSnapshot(iText, 'text imperative changes > removeChars');
    });

    test('insertChars', () async {
      final iText = await create();
      iText.insertChars('ab', null, 1);
      expect(iText.text, 'tabest');
      matchTextStateSnapshot(iText, 'text imperative changes > insertChars');
    });

    test('insertChars and removes chars', () async {
      final iText = await create();
      iText.insertChars('ab', null, 1, 2);
      expect(iText.text, 'tabst');
      matchTextStateSnapshot(
          iText, 'text imperative changes > insertChars and removes chars');
    });

    test('insertChars and removes chars', () async {
      final iText = await create();
      iText.insertChars('ab', null, 1, 4);
      expect(iText.text, 'tab');
      matchTextStateSnapshot(
          iText, 'text imperative changes > insertChars and removes chars', 3);
    });

    test('insertChars handles new lines correctly', () async {
      final iText = await create();
      iText.insertChars('ab\n\n', null, 1);
      matchTextStateSnapshot(iText,
          'text imperative changes > insertChars handles new lines correctly');
    });

    test('insertChars can accept some style for the new text', () async {
      final iText = await create();
      iText.insertChars(
        'ab\n\na',
        [
          {'fill': 'col1'},
          {'fill': 'col2'},
          {'fill': 'col3'},
          {'fill': 'col4'},
          {'fill': 'col5'},
        ],
        1,
      );
      matchTextStateSnapshot(iText,
          'text imperative changes > insertChars can accept some style for the new text');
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
      // the textarea caret stays at the cursor
      expect(textarea.selectionStart, 5);
      expect(textarea.selectionEnd, 5);
      // typing does not bring back the text from before the changes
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

  group('IText cursor animation snapshot', () {
    late FakeTimers clock;
    late Canvas canvas;

    setUp(() {
      clock = FakeTimers()..install();
      clock.runAllTimers();
      _RecordingIText.currentAnimation = [];
      canvas = Canvas(null, {'renderOnAddRemove': false});
    });

    tearDown(() async {
      canvas.cancelRequestedRender();
      clock.uninstall();
      await canvas.dispose();
    });

    List<String> currentAnimation() => _RecordingIText.currentAnimation;

    test('initDelayedCursor false - with delay', () {
      final iText = _RecordingIText('', {'canvas': canvas});
      iText.initDelayedCursor();
      clock.advanceTimersByTime(2000);
      expect(currentAnimation(),
          equals(_animationSnapshots['initDelayedCursor false - with delay']));
      iText.abortCursorAnimation();
    });

    test('initDelayedCursor true - with NO delay', () {
      final iText = _RecordingIText('', {'canvas': canvas});
      iText.initDelayedCursor(true);
      clock.advanceTimersByTime(2000);
      expect(
          currentAnimation(),
          equals(
              _animationSnapshots['initDelayedCursor true - with NO delay']));
      iText.abortCursorAnimation();
    });

    test('selectionStart/selection end will abort animation', () {
      final iText = _RecordingIText('asd', {'canvas': canvas});
      iText.initDelayedCursor(true);
      clock.advanceTimersByTime(160);
      iText.selectionStart = 0;
      iText.selectionEnd = 3;
      clock.advanceTimersByTime(2000);
      expect(
          currentAnimation(),
          equals(_animationSnapshots[
              'selectionStart/selection end will abort animation']));
      iText.abortCursorAnimation();
    });

    test('exiting from a canvas will abort animation', () {
      final iText = _RecordingIText('asd', {'canvas': canvas});
      iText.initDelayedCursor(true);
      clock.advanceTimersByTime(160);
      iText.canvas = null;
      clock.advanceTimersByTime(2000);
      expect(
          currentAnimation(),
          equals(_animationSnapshots[
              'exiting from a canvas will abort animation']));
      iText.abortCursorAnimation();
    });

    test('Animation is configurable - fast cursor with delay', () {
      final iText = _RecordingIText('', {'canvas': canvas});
      iText.cursorDelay = 200;
      iText.cursorDuration = 80;
      iText.initDelayedCursor();
      clock.advanceTimersByTime(1000);
      expect(
          currentAnimation(),
          equals(_animationSnapshots[
              'Animation is configurable - fast cursor with delay']));
      iText.abortCursorAnimation();
    });

    test('Animation is configurable - fast cursor with no delay', () {
      final iText = _RecordingIText('', {'canvas': canvas});
      iText.cursorDelay = 200;
      iText.cursorDuration = 80;
      iText.initDelayedCursor(true);
      clock.advanceTimersByTime(1000);
      expect(
          currentAnimation(),
          equals(_animationSnapshots[
              'Animation is configurable - fast cursor with no delay']));
      iText.abortCursorAnimation();
    });
  });

  group('IText _tick', () {
    test('enter Editing will call _tick', () {
      final iText = _TickSpyIText('hello\nhello');
      iText.enterEditing();
      expect(iText.tickCalls, contains(null)); // toHaveBeenCalledWith()
    });

    test('mouse up will fire an animation restart with 0 delay if is a click',
        () {
      final iText = _TickSpyIText('hello\nhello');
      iText.enterEditing();
      expect(iText.tickCalls, contains(null));
      iText.tickCalls.clear();
      iText.selected = true;
      iText.mouseUpHandler(FabricEvent({
        'e': web.MouseEvent('mouseup', web.MouseEventInit(button: 0)),
        'scenePoint': Point(),
        'viewportPoint': Point(),
        'isClick': true,
      }));
      expect(iText.tickCalls, contains(0));
    });
  });

  group('Itext enterEditing and exitEditing', () {
    var enterMock = 0;
    var exitMock = 0;

    tearDown(() {
      enterMock = 0;
      exitMock = 0;
    });

    test('Entering and leaving edit triggers the listener', () {
      final iText = IText('some word');
      iText.on('editing:entered', (_) => enterMock++);
      iText.on('editing:exited', (_) => exitMock++);
      iText.enterEditing();
      expect(enterMock, 1);
      iText.exitEditing();
      expect(exitMock, 1);
    });

    test('Entering and leaving edit does not trigger the listener', () {
      final iText = IText('some word');
      iText.on('editing:entered', (_) => enterMock++);
      iText.on('editing:exited', (_) => exitMock++);
      iText.enterEditingImpl();
      expect(enterMock, 0);
      iText.exitEditingImpl();
      expect(exitMock, 0);
    });
  });
}

const Map<String, List<String>> _animationSnapshots = {
  "Animation is configurable - fast cursor with delay": [
    "0.000",
    "1.000",
    "0.809",
    "0.309",
    "0.000",
    "1.000",
    "0.000",
    "0.049",
    "0.191",
    "0.412",
    "0.691",
    "1.000",
    "0.000",
    "1.000",
    "0.809",
    "0.309",
    "0.000",
    "1.000",
    "0.000",
    "0.049",
    "0.191",
    "0.412",
    "0.691",
    "1.000",
    "0.000",
    "1.000",
    "0.809",
    "0.309",
    "0.000",
    "1.000",
    "0.000",
    "0.049",
    "0.191",
    "0.412",
    "0.691",
    "1.000",
    "0.000",
    "1.000",
    "0.809"
  ],
  "Animation is configurable - fast cursor with no delay": [
    "0.000",
    "1.000",
    "0.809",
    "0.309",
    "0.000",
    "1.000",
    "0.000",
    "0.049",
    "0.191",
    "0.412",
    "0.691",
    "1.000",
    "0.000",
    "1.000",
    "0.809",
    "0.309",
    "0.000",
    "1.000",
    "0.000",
    "0.049",
    "0.191",
    "0.412",
    "0.691",
    "1.000",
    "0.000",
    "1.000",
    "0.809",
    "0.309",
    "0.000",
    "1.000",
    "0.000",
    "0.049",
    "0.191",
    "0.412",
    "0.691",
    "1.000",
    "0.000",
    "1.000",
    "0.809",
    "0.309",
    "0.000",
    "1.000",
    "0.000",
    "0.049",
    "0.191",
    "0.412"
  ],
  "exiting from a canvas will abort animation": [
    "0.000",
    "1.000",
    "0.996",
    "0.986",
    "0.969",
    "0.944"
  ],
  "initDelayedCursor false - with delay": [
    "0.000",
    "1.000",
    "0.996",
    "0.986",
    "0.969",
    "0.944",
    "0.914",
    "0.876",
    "0.833",
    "0.784",
    "0.729",
    "0.669",
    "0.605",
    "0.536",
    "0.463",
    "0.388",
    "0.309",
    "0.228",
    "0.146",
    "0.063",
    "0.000",
    "1.000",
    "0.000",
    "0.001",
    "0.004",
    "0.008",
    "0.014",
    "0.022",
    "0.031",
    "0.043",
    "0.056",
    "0.070",
    "0.086",
    "0.104",
    "0.124",
    "0.145",
    "0.167",
    "0.191",
    "0.216",
    "0.243",
    "0.271",
    "0.300",
    "0.331",
    "0.363",
    "0.395",
    "0.429",
    "0.464",
    "0.500",
    "0.537",
    "0.574",
    "0.612",
    "0.651",
    "0.691",
    "0.731",
    "0.772",
    "0.813",
    "0.854",
    "0.895",
    "0.937",
    "0.979",
    "1.000",
    "0.000"
  ],
  "initDelayedCursor true - with NO delay": [
    "0.000",
    "1.000",
    "0.996",
    "0.986",
    "0.969",
    "0.944",
    "0.914",
    "0.876",
    "0.833",
    "0.784",
    "0.729",
    "0.669",
    "0.605",
    "0.536",
    "0.463",
    "0.388",
    "0.309",
    "0.228",
    "0.146",
    "0.063",
    "0.000",
    "1.000",
    "0.000",
    "0.001",
    "0.004",
    "0.008",
    "0.014",
    "0.022",
    "0.031",
    "0.043",
    "0.056",
    "0.070",
    "0.086",
    "0.104",
    "0.124",
    "0.145",
    "0.167",
    "0.191",
    "0.216",
    "0.243",
    "0.271",
    "0.300",
    "0.331",
    "0.363",
    "0.395",
    "0.429",
    "0.464",
    "0.500",
    "0.537",
    "0.574",
    "0.612",
    "0.651",
    "0.691",
    "0.731",
    "0.772",
    "0.813",
    "0.854",
    "0.895",
    "0.937",
    "0.979",
    "1.000",
    "0.000",
    "1.000",
    "0.996",
    "0.986",
    "0.969",
    "0.944",
    "0.914",
    "0.876",
    "0.833",
    "0.784",
    "0.729",
    "0.669",
    "0.605",
    "0.536",
    "0.463",
    "0.388",
    "0.309",
    "0.228",
    "0.146",
    "0.063",
    "0.000",
    "1.000",
    "0.000",
    "0.001",
    "0.004",
    "0.008",
    "0.014",
    "0.022",
    "0.031",
    "0.043",
    "0.056",
    "0.070",
    "0.086",
    "0.104",
    "0.124",
    "0.145",
    "0.167",
    "0.191",
    "0.216",
    "0.243",
    "0.271",
    "0.300",
    "0.331",
    "0.363",
    "0.395",
    "0.429",
    "0.464",
    "0.500",
    "0.537",
    "0.574",
    "0.612",
    "0.651",
    "0.691",
    "0.731",
    "0.772",
    "0.813"
  ],
  "selectionStart/selection end will abort animation": [
    "0.000",
    "1.000",
    "0.996",
    "0.986",
    "0.969",
    "0.944"
  ],
};

const Map<String, Object?> _snapshots = {
  "text imperative changes > insertChars 1": {
    "charBounds": [
      [
        {"deltaY": 0, "height": 25, "kernedWidth": 7, "left": 0, "width": 7},
        {"deltaY": 0, "height": 25, "kernedWidth": 11, "left": 7, "width": 11},
        {"deltaY": 0, "height": 25, "kernedWidth": 13, "left": 18, "width": 13},
        {"deltaY": 0, "height": 25, "kernedWidth": 11, "left": 31, "width": 11},
        {"deltaY": 0, "height": 25, "kernedWidth": 10, "left": 42, "width": 10},
        {"deltaY": 0, "height": 25, "kernedWidth": 7, "left": 51, "width": 7},
        {"deltaY": 0, "height": 25, "kernedWidth": 0, "left": 58, "width": 0}
      ]
    ],
    "lines": [
      ["t", "a", "b", "e", "s", "t"]
    ],
    "styles": {
      "0": {
        "0": {"fill": "red"},
        "1": {"fill": "red"},
        "2": {"fill": "red"},
        "3": {"fill": "yellow"},
        "4": {"fill": "blue"},
        "5": {"fill": "green"}
      }
    },
    "text": ["t", "a", "b", "e", "s", "t"]
  },
  "text imperative changes > insertChars 2": {
    "fontSize": 25,
    "height": 28.25,
    "left": 0,
    "styles": [
      {
        "end": 3,
        "start": 0,
        "style": {"fill": "red"}
      },
      {
        "end": 4,
        "start": 3,
        "style": {"fill": "yellow"}
      },
      {
        "end": 5,
        "start": 4,
        "style": {"fill": "blue"}
      },
      {
        "end": 6,
        "start": 5,
        "style": {"fill": "green"}
      }
    ],
    "text": "tabest",
    "top": 0,
    "type": "IText",
    "width": 58.31
  },
  "text imperative changes > insertChars and removes chars 1": {
    "charBounds": [
      [
        {"deltaY": 0, "height": 25, "kernedWidth": 7, "left": 0, "width": 7},
        {"deltaY": 0, "height": 25, "kernedWidth": 11, "left": 7, "width": 11},
        {"deltaY": 0, "height": 25, "kernedWidth": 13, "left": 18, "width": 13},
        {"deltaY": 0, "height": 25, "kernedWidth": 10, "left": 31, "width": 10},
        {"deltaY": 0, "height": 25, "kernedWidth": 7, "left": 40, "width": 7},
        {"deltaY": 0, "height": 25, "kernedWidth": 0, "left": 47, "width": 0}
      ]
    ],
    "lines": [
      ["t", "a", "b", "s", "t"]
    ],
    "styles": {
      "0": {
        "0": {"fill": "red"},
        "1": {"fill": "red"},
        "2": {"fill": "red"},
        "3": {"fill": "blue"},
        "4": {"fill": "green"}
      }
    },
    "text": ["t", "a", "b", "s", "t"]
  },
  "text imperative changes > insertChars and removes chars 2": {
    "fontSize": 25,
    "height": 28.25,
    "left": 0,
    "styles": [
      {
        "end": 3,
        "start": 0,
        "style": {"fill": "red"}
      },
      {
        "end": 4,
        "start": 3,
        "style": {"fill": "blue"}
      },
      {
        "end": 5,
        "start": 4,
        "style": {"fill": "green"}
      }
    ],
    "text": "tabst",
    "top": 0,
    "type": "IText",
    "width": 47.22
  },
  "text imperative changes > insertChars and removes chars 3": {
    "charBounds": [
      [
        {"deltaY": 0, "height": 25, "kernedWidth": 7, "left": 0, "width": 7},
        {"deltaY": 0, "height": 25, "kernedWidth": 11, "left": 7, "width": 11},
        {"deltaY": 0, "height": 25, "kernedWidth": 13, "left": 18, "width": 13},
        {"deltaY": 0, "height": 25, "kernedWidth": 0, "left": 31, "width": 0}
      ]
    ],
    "lines": [
      ["t", "a", "b"]
    ],
    "styles": {
      "0": {
        "0": {"fill": "red"},
        "1": {"fill": "red"},
        "2": {"fill": "red"}
      }
    },
    "text": ["t", "a", "b"]
  },
  "text imperative changes > insertChars and removes chars 4": {
    "fontSize": 25,
    "height": 28.25,
    "left": 0,
    "styles": [
      {
        "end": 3,
        "start": 0,
        "style": {"fill": "red"}
      }
    ],
    "text": "tab",
    "top": 0,
    "type": "IText",
    "width": 30.54
  },
  "text imperative changes > insertChars can accept some style for the new text 1":
      {
    "charBounds": [
      [
        {"deltaY": 0, "height": 25, "kernedWidth": 7, "left": 0, "width": 7},
        {"deltaY": 0, "height": 25, "kernedWidth": 11, "left": 7, "width": 11},
        {"deltaY": 0, "height": 25, "kernedWidth": 13, "left": 18, "width": 13},
        {"deltaY": 0, "height": 25, "kernedWidth": 0, "left": 31, "width": 0}
      ],
      [
        {"deltaY": 0, "height": 25, "kernedWidth": 0, "left": 0, "width": 0}
      ],
      [
        {"deltaY": 0, "height": 25, "kernedWidth": 11, "left": 0, "width": 11},
        {"deltaY": 0, "height": 25, "kernedWidth": 11, "left": 11, "width": 11},
        {"deltaY": 0, "height": 25, "kernedWidth": 10, "left": 22, "width": 10},
        {"deltaY": 0, "height": 25, "kernedWidth": 7, "left": 32, "width": 7},
        {"deltaY": 0, "height": 25, "kernedWidth": 0, "left": 39, "width": 0}
      ]
    ],
    "lines": [
      ["t", "a", "b"],
      [],
      ["a", "e", "s", "t"]
    ],
    "styles": {
      "0": {
        "0": {"fill": "red"},
        "1": {"fill": "col1"},
        "2": {"fill": "col2"}
      },
      "1": {
        "0": {"fill": "col4"}
      },
      "2": {
        "0": {"fill": "col5"},
        "1": {"fill": "yellow"},
        "2": {"fill": "blue"},
        "3": {"fill": "green"}
      }
    },
    "text": ["t", "a", "b", "\n", "\n", "a", "e", "s", "t"]
  },
  "text imperative changes > insertChars can accept some style for the new text 2":
      {
    "fontSize": 25,
    "height": 93.79,
    "left": 0,
    "styles": [
      {
        "end": 1,
        "start": 0,
        "style": {"fill": "red"}
      },
      {
        "end": 2,
        "start": 1,
        "style": {"fill": "col1"}
      },
      {
        "end": 3,
        "start": 2,
        "style": {"fill": "col2"}
      },
      {
        "end": 4,
        "start": 3,
        "style": {"fill": "col5"}
      },
      {
        "end": 5,
        "start": 4,
        "style": {"fill": "yellow"}
      },
      {
        "end": 6,
        "start": 5,
        "style": {"fill": "blue"}
      },
      {
        "end": 7,
        "start": 6,
        "style": {"fill": "green"}
      }
    ],
    "text": "tab\n\naest",
    "top": 0,
    "type": "IText",
    "width": 38.87
  },
  "text imperative changes > insertChars handles new lines correctly 1": {
    "charBounds": [
      [
        {"deltaY": 0, "height": 25, "kernedWidth": 7, "left": 0, "width": 7},
        {"deltaY": 0, "height": 25, "kernedWidth": 11, "left": 7, "width": 11},
        {"deltaY": 0, "height": 25, "kernedWidth": 13, "left": 18, "width": 13},
        {"deltaY": 0, "height": 25, "kernedWidth": 0, "left": 31, "width": 0}
      ],
      [
        {"deltaY": 0, "height": 25, "kernedWidth": 0, "left": 0, "width": 0}
      ],
      [
        {"deltaY": 0, "height": 25, "kernedWidth": 11, "left": 0, "width": 11},
        {"deltaY": 0, "height": 25, "kernedWidth": 10, "left": 11, "width": 10},
        {"deltaY": 0, "height": 25, "kernedWidth": 7, "left": 21, "width": 7},
        {"deltaY": 0, "height": 25, "kernedWidth": 0, "left": 28, "width": 0}
      ]
    ],
    "lines": [
      ["t", "a", "b"],
      [],
      ["e", "s", "t"]
    ],
    "styles": {
      "0": {
        "0": {"fill": "red"},
        "1": {"fill": "red"},
        "2": {"fill": "red"}
      },
      "1": {
        "0": {"fill": "red"}
      },
      "2": {
        "0": {"fill": "yellow"},
        "1": {"fill": "blue"},
        "2": {"fill": "green"}
      }
    },
    "text": ["t", "a", "b", "\n", "\n", "e", "s", "t"]
  },
  "text imperative changes > insertChars handles new lines correctly 2": {
    "fontSize": 25,
    "height": 93.79,
    "left": 0,
    "styles": [
      {
        "end": 3,
        "start": 0,
        "style": {"fill": "red"}
      },
      {
        "end": 4,
        "start": 3,
        "style": {"fill": "yellow"}
      },
      {
        "end": 5,
        "start": 4,
        "style": {"fill": "blue"}
      },
      {
        "end": 6,
        "start": 5,
        "style": {"fill": "green"}
      }
    ],
    "text": "tab\n\nest",
    "top": 0,
    "type": "IText",
    "width": 30.54
  },
  "text imperative changes > removeChars 1": {
    "charBounds": [
      [
        {"deltaY": 0, "height": 25, "kernedWidth": 7, "left": 0, "width": 7},
        {"deltaY": 0, "height": 25, "kernedWidth": 7, "left": 7, "width": 7},
        {"deltaY": 0, "height": 25, "kernedWidth": 0, "left": 14, "width": 0}
      ]
    ],
    "lines": [
      ["t", "t"]
    ],
    "styles": {
      "0": {
        "0": {"fill": "red"},
        "1": {"fill": "green"}
      }
    },
    "text": ["t", "t"]
  },
  "text imperative changes > removeChars 2": {
    "fontSize": 25,
    "height": 28.25,
    "left": 0,
    "styles": [
      {
        "end": 1,
        "start": 0,
        "style": {"fill": "red"}
      },
      {
        "end": 2,
        "start": 1,
        "style": {"fill": "green"}
      }
    ],
    "text": "tt",
    "top": 0,
    "type": "IText",
    "width": 13.89
  },
};
