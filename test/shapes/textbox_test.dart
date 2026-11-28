// Port of fabric.js `src/shapes/Textbox.spec.ts`
// (+ `__snapshots__/Textbox.spec.ts.snap`).
@TestOn('browser')
library;

import 'package:fabric_dart/src/canvas/canvas.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/shapes/i_text/i_text.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:fabric_dart/src/shapes/text/text.dart';
import 'package:fabric_dart/src/shapes/textbox.dart';
import 'package:fabric_dart/src/util/misc/text_styles.dart';
import 'package:test/test.dart';

import '../support/matchers.dart';
import '../support/utils.dart';

/// vitest `toEqual`/snapshots treat `undefined` properties as missing.
Map<String, dynamic> withoutUndefined(Map<String, dynamic> m) =>
    Map<String, dynamic>.of(m)
      ..removeWhere(
          (k, v) => v == null && (k == 'path' || k == 'textDecorationColor'));

/// TS `toMatchObjectSnapshot({ includeDefaultValues })`.
Map<String, dynamic> objectSnapshotOf(FabricObject object,
    {bool? includeDefaultValues}) {
  final restore = object.includeDefaultValues;
  object.includeDefaultValues = includeDefaultValues ?? restore;
  final serialized = object.toObject();
  object.includeDefaultValues = restore;
  return withoutUndefined(objectSnapshot(serialized));
}

Map<String, dynamic> _snapshot(String name) =>
    withoutUndefined(Map<String, dynamic>.from(_snapshots[name] as Map));

Map<String, dynamic> _wrappedStyles() => {
      '0': {
        '5': {'fill': 'red'},
        '6': {'fill': 'red'},
        '7': {'fill': 'red'},
        '8': {'fill': 'red'},
      },
      '1': {
        '3': {'underline': true},
        '4': {'underline': true},
        '5': {'underline': true},
      },
      '2': {
        '0': {'underline': true},
        '1': {'underline': true},
      },
    };

void main() {
  group('Textbox', () {
    late Canvas canvas;

    setUpAll(() {
      canvas = Canvas();
    });

    tearDown(() {
      canvas.clear();
    });

    test('fromObject', () async {
      final textbox =
          await Textbox.fromObject({'text': 'The quick \nbrown \nfox'});
      expect(objectSnapshotOf(textbox), equals(_snapshot('fromObject 1')));
      expect(objectSnapshotOf(textbox, includeDefaultValues: false),
          equals(_snapshot('fromObject 2')));
    });

    test('toObject with styles', () {
      final textbox = Textbox('The quick \nbrown \nfox',
          {'width': 120, 'styles': _wrappedStyles()});
      expect(objectSnapshotOf(textbox),
          equals(_snapshot('toObject with styles 1')));
    });

    test('stylesToArray edge case', () {
      final textbox = Textbox('The quick \nbrown \nfox', {
        'width': 120,
        'styles': {
          '0': {
            '5': {'fill': 'red'},
            '6': {'fill': 'red'},
            '7': {'fill': 'red'},
            '8': {'fill': 'red'},
            '9': {'fill': 'red'},
            '10': {'fill': 'red'},
          },
          '2': {
            '0': {'fill': 'red'},
          },
        },
      });
      expect(textbox.toObject()['styles'],
          equals(_snapshots['stylesToArray edge case 1']));
    });

    test('fromObject with styles', () async {
      final textbox = Textbox('The quick \nbrown \nfox',
          {'width': 120, 'styles': _wrappedStyles()});
      final textbox2 = await Textbox.fromObject(textbox.toObject());
      expect(textbox2.toObject(), equals(textbox.toObject()));
      expect(!identical(textbox2.styles, textbox.styles), isTrue);
      for (final a in textbox2.styles.keys) {
        for (final b in textbox2.styles[a]!.keys) {
          expect(!identical(textbox2.styles[a]![b], textbox.styles[a]![b]),
              isTrue);
          expect(textbox2.styles[a]![b], equals(textbox.styles[a]![b]));
        }
      }
    });

    test('constructor', () {
      final textbox = Textbox('test');
      expect(textbox, isA<Textbox>(), reason: 'should be instance of Textbox');
      expect(textbox, isA<IText>(), reason: 'should be instance of IText');
      expect(textbox, isA<FabricText>(),
          reason: 'should be instance of FabricText');
    });

    test('constructor with width', () {
      final textbox = Textbox('test', {'width': 400});
      expect(textbox.width, 400, reason: 'width is taken by contstructor');
    });

    test('constructor with width too small', () {
      final textbox = Textbox('test', {'width': 5});
      expect(jsRound(textbox.width), 56,
          reason: 'width is calculated by constructor');
    });

    test('initial properties', () {
      final textbox = Textbox('test');
      expect(textbox.text, 'test', reason: 'text value should be set');
      expect(textbox.constructorType, 'Textbox',
          reason: 'constructor type should be Textbox');
      expect(textbox.styles, equals({}),
          reason: 'styles should be empty object');
      // TS `Textbox.cacheProperties` (static inherited from FabricText).
      expect(textbox.constructorCacheProperties.contains('width'), isTrue,
          reason: 'width is in cacheProperties');
    });

    test('isEndOfWrapping', () {
      final textbox = Textbox('a q o m s g\np q r s t w', {'width': 70});
      expect(textbox.isEndOfWrapping(0), isFalse,
          reason: 'first line is not end of wrapping');
      expect(textbox.isEndOfWrapping(1), isFalse,
          reason: 'second line is not end of wrapping');
      expect(textbox.isEndOfWrapping(2), isTrue,
          reason: 'line before an hard break is end of wrapping');
      expect(textbox.isEndOfWrapping(3), isFalse,
          reason: 'line 3 is not end of wrapping');
      expect(textbox.isEndOfWrapping(4), isFalse,
          reason: 'line 4 is not end of wrapping');
      expect(textbox.isEndOfWrapping(5), isTrue,
          reason: 'last line is end of wrapping');
    });

    test('_removeExtraneousStyles', () {
      final textbox = Textbox('a q o m s g\np q r s t w', {
        'width': 40,
        'styles': {
          for (var i = 0; i <= 5; i++)
            i: {
              0: {'fontSize': 4}
            },
        },
      });
      expect(
          textbox.styles[3],
          equals({
            0: {'fontSize': 4}
          }),
          reason: 'style line 3 exists');
      expect(
          textbox.styles[4],
          equals({
            0: {'fontSize': 4}
          }),
          reason: 'style line 4 exists');
      expect(
          textbox.styles[5],
          equals({
            0: {'fontSize': 4}
          }),
          reason: 'style line 5 exists');
      textbox.$removeExtraneousStyles();
      expect(textbox.styles[2], isNull,
          reason: 'style line 2 has been removed');
      expect(textbox.styles[3], isNull,
          reason: 'style line 3 has been removed');
      expect(textbox.styles[4], isNull,
          reason: 'style line 4 has been removed');
      expect(textbox.styles[5], isNull,
          reason: 'style line 5 has been removed');
    });

    test('isEmptyStyles', () {
      final textbox = Textbox('x x', {
        'width': 5,
        'styles': {
          0: {
            0: {'fill': 'red'}
          }
        },
      });
      expect(textbox.$textLines.length, 2, reason: 'lines are wrapped');
      expect(textbox.$unwrappedTextLines.length, 1,
          reason: 'there is only one text line');
      expect(textbox.isEmptyStyles(), isFalse, reason: 'style is not empty');
      expect(textbox.isEmptyStyles(0), isFalse,
          reason: 'style is not empty at line 0');
      expect(textbox.isEmptyStyles(1), isTrue,
          reason: 'style is empty at line 1');
    });

    test('isEmptyStyles checks later lines when the line index is omitted', () {
      final textbox = Textbox('first\nsecond', {
        'styles': {
          1: {
            0: {'fill': 'red'}
          }
        },
      });
      expect(textbox.isEmptyStyles(), isFalse);
      expect(textbox.isEmptyStyles(0), isTrue);
      expect(textbox.isEmptyStyles(1), isFalse);
      textbox.styles = {
        1: {0: {}}
      };
      expect(textbox.isEmptyStyles(), isTrue);
    });

    test('isEmptyStyles does not crash on null styles', () {
      final textbox = Textbox('x x', {'width': 5});
      textbox.styles = {};
      expect(textbox.$textLines.length, 2, reason: 'lines are wrapped');
      expect(textbox.$unwrappedTextLines.length, 1,
          reason: 'there is only one text line');
      expect(textbox.isEmptyStyles(1), isTrue, reason: 'style is empty');
      expect(textbox.isEmptyStyles(), isTrue, reason: 'all styles are empty');
    });

    test('isEmptyStyles alternate lines', () {
      final textbox = Textbox('xa xb xc xd xe\nya yb', {
        'width': 5,
        'styles': {
          0: {
            0: {'fill': 'red'},
            1: {'fill': 'blue'},
            9: {'fill': 'red'},
            10: {'fill': 'blue'},
          },
          1: {
            3: {'fill': 'red'},
            4: {'fill': 'blue'},
          },
        },
      });
      expect(textbox.$textLines.length, 7, reason: 'lines are wrapped');
      expect(textbox.$unwrappedTextLines.length, 2,
          reason: 'there is only one text line');
      expect(textbox.isEmptyStyles(), isFalse, reason: 'style is not empty');
      expect(textbox.isEmptyStyles(0), isFalse,
          reason: 'style is not empty at line 0');
      expect(textbox.isEmptyStyles(1), isTrue,
          reason: 'style is empty at line 1');
      expect(textbox.isEmptyStyles(2), isTrue,
          reason: 'style is empty at line 2');
      expect(textbox.isEmptyStyles(3), isFalse,
          reason: 'style is empty at line 3');
      expect(textbox.isEmptyStyles(4), isTrue,
          reason: 'style is empty at line 4');
      expect(textbox.isEmptyStyles(5), isTrue,
          reason: 'style is empty at line 5');
      expect(textbox.isEmptyStyles(6), isFalse,
          reason: 'style is empty at line 6');
    });

    test('wrapping with charspacing', () {
      final textbox = Textbox('xa xb xc xd xe ya yb id', {'width': 190});
      expect(textbox.textLines[0], 'xa xb xc xd',
          reason: 'first line match expectations');
      textbox.charSpacing = 100;
      textbox.initDimensions();
      expect(textbox.textLines[0], 'xa xb xc',
          reason: 'first line match expectations spacing 100');
      textbox.charSpacing = 300;
      textbox.initDimensions();
      expect(textbox.textLines[0], 'xa xb',
          reason: 'first line match expectations spacing 300');
      textbox.charSpacing = 800;
      textbox.initDimensions();
      expect(textbox.textLines[0], 'xa',
          reason: 'first line match expectations spacing 800');
    });

    test('wrapping with splitByGrapheme and styles', () {
      const value = 'xaxbxcxdeyaybid';
      final textbox = Textbox(value, {
        'width': 190,
        'splitByGrapheme': true,
        'styles': stylesFromArray([
          {
            'style': {'fontWeight': 'bold', 'fontSize': 64},
            'start': 0,
            'end': 9,
          },
        ], value),
      });
      expect(textbox.textLines, equals(['xaxbx', 'cxdeyay', 'bid']),
          reason: 'lines match splitByGrapheme with styles');
    });

    test('wrapping with largestWordWidth and styles', () {
      const value = 'xaxbxc xdeyayb id sdgjhgsdg';
      final textbox = Textbox(value, {
        'width': 190,
        'styles': stylesFromArray([
          {
            'style': {'fontWeight': 'bold', 'fontSize': 64},
            'start': 0,
            'end': 10,
          },
        ], value),
      });
      expect(
          textbox.textLines, equals(['xaxbxc', 'xdeyayb', 'id', 'sdgjhgsdg']),
          reason: 'lines match largestWordWidth with styles');
    });

    test('wrapping with charspacing and splitByGrapheme positive', () {
      final textbox = Textbox('xaxbxcxdeyaybid',
          {'width': 190, 'splitByGrapheme': true, 'charSpacing': 400});
      expect(textbox.textLines, equals(['xaxbx', 'cxdey', 'aybid']),
          reason: 'lines match splitByGrapheme charSpacing 400');
    });

    test('wrapping with charspacing and splitByGrapheme negative', () {
      final textbox = Textbox('xaxbxcxdeyaybid',
          {'width': 190, 'splitByGrapheme': true, 'charSpacing': -100});
      expect(textbox.textLines, equals(['xaxbxcxdeyay', 'bid']),
          reason: 'lines match splitByGrapheme charSpacing -100');
    });

    List<Map<String, Object>> wordsDataOf(List words) => [
          for (final w in words) {'word': w.word, 'width': w.width},
        ];

    test('Measure words', () {
      final textbox = Textbox('word word\nword\nword', {'width': 300});
      final data = textbox.getGraphemeDataForRender(textbox.textLines);
      final wordsData = data.wordsData;
      final largestWordWidth = data.largestWordWidth;
      expect(
          wordsDataOf(wordsData[0]),
          equals([
            {
              'word': ['w', 'o', 'r', 'd'],
              'width': largestWordWidth
            },
            {
              'word': ['w', 'o', 'r', 'd'],
              'width': largestWordWidth
            },
          ]),
          reason: 'All words have the same length line 0');
      expect(
          wordsDataOf(wordsData[1]),
          equals([
            {
              'word': ['w', 'o', 'r', 'd'],
              'width': largestWordWidth
            },
          ]),
          reason: 'All words have the same length line1');
      expect(jsRound(largestWordWidth), 82, reason: 'largest word is 82');
    });

    test('Measure words with styles', () {
      final textbox = Textbox('word word\nword\nword', {'width': 300});
      textbox.styles = {
        0: {
          5: {'fontSize': 100},
          6: {'fontSize': 100},
          7: {'fontSize': 100},
          8: {'fontSize': 100},
        },
        2: {
          0: {'fontSize': 200},
          1: {'fontSize': 200},
          2: {'fontSize': 200},
          3: {'fontSize': 200},
        },
      };
      final data = textbox.getGraphemeDataForRender(textbox.textLines);
      final wordsData = data.wordsData;
      final largestWordWidth = data.largestWordWidth;
      expect(jsRound(wordsData[0][0].width), 82,
          reason: 'unstyle word is 82 wide');
      expect(jsRound(wordsData[0][1].width), 206,
          reason: 'unstyle word is 206 wide');
      expect(
          wordsDataOf(wordsData[2]),
          equals([
            {
              'word': ['w', 'o', 'r', 'd'],
              'width': largestWordWidth
            },
          ]),
          reason: 'All words have the same length line1');
      expect(jsRound(largestWordWidth), 411, reason: 'largest word is 411');
    });

    test('wrapping with different things', () {
      final textbox = Textbox('xa xb\txc\rxd xe ya yb id', {'width': 16});
      expect(textbox.textLines[0], 'xa', reason: '0 line match expectations');
      expect(textbox.textLines[1], 'xb', reason: '1 line match expectations');
      expect(textbox.textLines[2], 'xc', reason: '2 line match expectations');
      expect(textbox.textLines[3], 'xd', reason: '3 line match expectations');
      expect(textbox.textLines[4], 'xe', reason: '4 line match expectations');
      expect(textbox.textLines[5], 'ya', reason: '5 line match expectations');
      expect(textbox.textLines[6], 'yb', reason: '6 line match expectations');
    });

    test('wrapping with splitByGrapheme', () {
      final textbox =
          Textbox('xaxbxcxdxeyaybid', {'width': 1, 'splitByGrapheme': true});
      expect(textbox.textLines[0], 'x',
          reason: '0 line match expectations splitByGrapheme');
      expect(textbox.textLines[1], 'a',
          reason: '1 line match expectations splitByGrapheme');
      expect(textbox.textLines[2], 'x',
          reason: '2 line match expectations splitByGrapheme');
      expect(textbox.textLines[3], 'b',
          reason: '3 line match expectations splitByGrapheme');
      expect(textbox.textLines[4], 'x',
          reason: '4 line match expectations splitByGrapheme');
      expect(textbox.textLines[5], 'c',
          reason: '5 line match expectations splitByGrapheme');
    });

    test('wrapping with custom space', () {
      final textbox = Textbox('xa xb xc xd xe ya yb id', {'width': 2000});
      final wordsData =
          textbox.getGraphemeDataForRender(['xa xb xc xd xe ya yb id']);
      final line1 = textbox.$wrapLine(0, 100, wordsData, 0);
      final expected1 = [
        ['x', 'a', ' ', 'x', 'b'],
        ['x', 'c', ' ', 'x', 'd'],
        ['x', 'e', ' ', 'y', 'a'],
        ['y', 'b', ' ', 'i', 'd'],
      ];
      expect(line1, equals(expected1), reason: 'line1 match expected');
      expect(textbox.dynamicMinWidth, 40, reason: 'texbox width is 40');

      final line2 = textbox.$wrapLine(0, 100, wordsData, 50);
      final expected2 = [
        ['x', 'a'],
        ['x', 'b'],
        ['x', 'c'],
        ['x', 'd'],
        ['x', 'e'],
        ['y', 'a'],
        ['y', 'b'],
        ['i', 'd'],
      ];
      expect(line2, equals(expected2), reason: 'line2 match expected');
      expect(textbox.dynamicMinWidth, 90, reason: 'texbox width is 90');
    });

    test('wrapping an empty line', () {
      final textbox = Textbox('', {'width': 10});
      final wordsData = textbox.getGraphemeDataForRender(['']);
      final line1 = textbox.$wrapLine(0, 100, wordsData, 0);
      expect(line1, equals([[]]), reason: 'wrapping without splitByGrapheme');
      textbox.splitByGrapheme = true;
      final line2 = textbox.$wrapLine(0, 100, wordsData, 0);
      expect(line2, equals([[]]), reason: 'wrapping with splitByGrapheme');
    });

    test('wrapping respects max line width', () {
      const a = 'xaxbxc xdxeyaybid xaxbxc';
      const b = 'xaxbxcxdxeyaybidxaxbxcxdxeyaybid';
      for (final order in [true, false]) {
        for (final space in [true, false]) {
          final ordered = order ? [a, b] : [b, a];
          final text = ordered.join(space ? ' ' : '\n');
          final lines = Textbox(text).$textLines;
          expect(lines, equals(ordered.map((line) => line.split('')).toList()),
              reason: 'max line width should be respected for $text');
        }
      }
    });

    test('texbox will change width from the mr corner', () {
      final text = Textbox('xa xb xc xd xe ya yb id', {'strokeWidth': 0});
      text.setPositionByOrigin(Point(0, 0), 'left', 'top');
      canvas.add([text]);
      canvas.setActiveObject(text);

      final eventStub = createPointerEvent(
        clientX: text.width,
        clientY: text.oCoords['mr']!.corner.tl.y + 1,
        type: 'mousedown',
        target: canvas.upperCanvasEl,
      );

      final originalWidth = text.width;

      canvas.$onMouseDown(eventStub);
      canvas.$onMouseMove(createPointerEvent(
        clientX: eventStub.clientX + 20,
        clientY: eventStub.clientY,
        type: 'mousemove',
        target: canvas.upperCanvasEl,
      ));
      canvas.$onMouseUp(createPointerEvent(
        clientX: eventStub.clientX + 20,
        clientY: eventStub.clientY,
        type: 'mouseup',
        target: canvas.upperCanvasEl,
      ));

      expect(text.width, originalWidth + 20, reason: 'width increased');
    });

    test('texbox will change width from the ml corner', () {
      final text =
          Textbox('xa xb xc xd xe ya yb id', {'strokeWidth': 0, 'left': 40});
      text.setPositionByOrigin(Point(40, 0), 'left', 'top');
      canvas.add([text]);
      canvas.setActiveObject(text);

      final eventStub = createPointerEvent(
        clientX: text.left - text.width / 2,
        clientY: text.oCoords['ml']!.corner.tl.y + 2,
        type: 'mousedown',
        target: canvas.upperCanvasEl,
      );

      final originalWidth = text.width;

      canvas.$onMouseDown(eventStub);
      canvas.$onMouseMove(createPointerEvent(
        clientX: eventStub.clientX - 20,
        clientY: eventStub.clientY,
        type: 'mousemove',
        target: canvas.upperCanvasEl,
      ));
      canvas.$onMouseUp(createPointerEvent(
        clientX: eventStub.clientX + 20,
        clientY: eventStub.clientY,
        type: 'mouseup',
        target: canvas.upperCanvasEl,
      ));

      expect(text.width, originalWidth + 20, reason: 'width increased');
    });

    test('_removeExtraneousStyles for textbox', () {
      final iText = Textbox('a\nqqo', {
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

    test('get2DCursorLocation with splitByGrapheme', () {
      final iText = Textbox(
          'aaaaaaaaaaaaaaaaaaaaaaaa', {'width': 60, 'splitByGrapheme': true});
      var loc = iText.get2DCursorLocation();
      expect(loc.lineIndex, 0, reason: 'initial cursor line should be 0');
      expect(loc.charIndex, 0, reason: 'initial cursor position should be 0');

      iText.selectionStart = iText.selectionEnd = 4;
      loc = iText.get2DCursorLocation();
      expect(loc.lineIndex, 1, reason: 'selection end 4 line 1');
      expect(loc.charIndex, 1, reason: 'selection end 4 char 1');

      iText.selectionStart = iText.selectionEnd = 7;
      loc = iText.get2DCursorLocation();
      expect(loc.lineIndex, 2, reason: 'selection end 7 line 2');
      expect(loc.charIndex, 1, reason: 'selection end 7 char 1');

      iText.selectionStart = iText.selectionEnd = 14;
      loc = iText.get2DCursorLocation();
      expect(loc.lineIndex, 4, reason: 'selection end 14 line 4');
      expect(loc.charIndex, 2, reason: 'selection end 14 char 2');
    });

    void checkMissingNewline(Textbox textbox, List<String> lines,
        List<int> hardBreaks, List<List<int>> cursor, String linesReason,
        {bool splitByGrapheme = false}) {
      expect(textbox.textLines, equals(lines), reason: linesReason);
      for (var i = 0; i < hardBreaks.length; i++) {
        final offset = textbox.missingNewlineOffset(i);
        expect(offset, hardBreaks[i],
            reason: splitByGrapheme
                ? 'line $i expect missingNewlineOffset: ${hardBreaks[i]}'
                : 'line $i expect ${hardBreaks[i]}');
      }
      var loc = textbox.get2DCursorLocation();
      expect(loc.lineIndex, 0, reason: 'initial cursor line should be 0');
      expect(loc.charIndex, 0, reason: 'initial cursor position should be 0');
      for (final c in cursor) {
        final selection = c[0], lineIndex = c[1], charIndex = c[2];
        textbox.selectionStart = textbox.selectionEnd = selection;
        loc = textbox.get2DCursorLocation();
        expect(loc.lineIndex, lineIndex,
            reason: 'selection end $selection line $lineIndex');
        expect(loc.charIndex, charIndex,
            reason: 'selection end $selection char $charIndex');
      }
    }

    test('missingNewlineOffset with splitByGrapheme', () {
      final textbox = Textbox('aaa\naaaaaa\na\naaaaaaaaaaaa\n aaa',
          {'width': 80, 'splitByGrapheme': true});
      checkMissingNewline(
        textbox,
        ['aaa', 'aaaa', 'aa', 'a', 'aaaa', 'aaaa', 'aaaa', ' aaa'],
        [1, 0, 1, 1, 0, 0, 1, 1],
        [
          [1, 0, 1], //  a|aa
          [4, 1, 0], //  |aaaa
          [9, 2, 1], //  a|a
          [11, 3, 0], // |a
          [14, 4, 1], // a|aaa
          [20, 5, 3], // aaa|a
          [22, 6, 1], // a|aaa
          [29, 7, 3], //  aa|a
        ],
        'wrap line by width',
        splitByGrapheme: true,
      );
    });

    test('missingNewlineOffset with normal split 1', () {
      final textbox =
          Textbox('aaa\naaaaaa\na\naaaaaaaaaaaa\n aaa', {'width': 80});
      checkMissingNewline(
        textbox,
        ['aaa', 'aaaaaa', 'a', 'aaaaaaaaaaaa', ' aaa'],
        [1, 1, 1, 1, 1], // it has to always return 1
        [
          [1, 0, 1], //  a|aa
          [4, 1, 0], //  |aaaaaa
          [12, 2, 1], //  a|
          [22, 3, 9], // aaaaaaaaa|aaa
          [28, 4, 2], //  a|aa
        ],
        'wrap by largestWordWidth',
      );
    });

    test('missingNewlineOffset with normal split and short word', () {
      final textbox = Textbox(
          'aaa\naaaaaa          \na\naaaaaaa aaaaa\n aaa', {'width': 80});
      checkMissingNewline(
        textbox,
        ['aaa', 'aaaaaa ', '        ', 'a', 'aaaaaaa', 'aaaaa', ' aaa'],
        // Note: currently, lineIndex 2 and 4 no hardBreak but still removed a space
        [1, 1, 1, 1, 1, 1, 1],
        [
          [1, 0, 1], //  a|aa
          [4, 1, 0], //  |aaaaaa
          [13, 2, 1], // 8 space
          [22, 3, 1], // a|
          [29, 4, 6], // aaaaaa|a
          [32, 5, 1], // a|aaaa
          [38, 6, 1], //  |aaa
        ],
        'wrap by largestWordWidth',
      );
    });

    test('_getLineStyle', () {
      final textbox = Textbox('aaa aaq ggg gg\noee eee', {
        'styles': {
          1: {
            0: {'fontSize': 4}
          }
        },
        'width': 80,
      });
      expect(textbox.$getLineStyle(0), isFalse,
          reason: 'wrapped line 0 has no style');
      expect(textbox.$getLineStyle(1), isFalse,
          reason: 'wrapped line 1 has no style');
      expect(textbox.$getLineStyle(4), isTrue,
          reason: 'wrapped line 2 has style');
    });

    test('_setLineStyle', () {
      final textbox = Textbox('aaa aaq ggg gg\noee eee', {
        'styles': {
          1: {
            0: {'fontSize': 4}
          }
        },
        'width': 80,
      });
      for (var i = 0; i < 4; i++) {
        expect(textbox.$getLineStyle(i), isFalse,
            reason: 'wrapped line $i has no style');
      }
      expect(textbox.styles[0], isNull, reason: 'style is undefined');
      textbox.$setLineStyle(0);
      for (var i = 0; i < 4; i++) {
        expect(textbox.$getLineStyle(i), isTrue,
            reason: 'wrapped line $i has style');
      }
      expect(textbox.styles[0], equals({}), reason: 'style is an empty object');
    });

    Map<int, Map<String, dynamic>> charStyles(String text) => {
          for (var index = 0; index < text.length; index++)
            index: {'fontSize': 4}
        };

    test('_deleteStyleDeclaration', () {
      const text = 'aaa aaq ggg gg oee eee';
      final textbox = Textbox(text, {
        'styles': {0: charStyles(text)},
        'width': 5,
      });
      textbox.$deleteStyleDeclaration(2, 2);
      expect(textbox.styles[0]![10], isNull, reason: 'style has been removed');
    });

    test('_setStyleDeclaration', () {
      const text = 'aaa aaq ggg gg oee eee';
      final textbox = Textbox(text, {
        'styles': {0: charStyles(text)},
        'width': 5,
      });
      final newStyle = <String, dynamic>{'fontSize': 10};
      textbox.$setStyleDeclaration(2, 2, newStyle);
      expect(identical(textbox.styles[0]![10], newStyle), isTrue,
          reason: 'style has been changed');
    });

    test('styleHas', () {
      final textbox = Textbox('aaa aaq ggg gg oee eee', {
        'styles': {
          0: {
            0: {'fontSize': 4},
            1: {'fontSize': 4},
            2: {'fontSize': 4},
            4: {'fontFamily': 'Arial'},
            5: {'fontFamily': 'Arial'},
            6: {'fontFamily': 'Arial'},
          },
        },
        'width': 5,
      });
      expect(textbox.styleHas('fontSize'), isTrue,
          reason: 'style has fontSize');
      expect(textbox.styleHas('fontSize', 0), isTrue,
          reason: 'style has fontSize on line 0');
      expect(textbox.styleHas('fontFamily'), isTrue,
          reason: 'style has fontFamily');
      expect(textbox.styleHas('fontFamily', 1), isTrue,
          reason: 'style has fontFamily on line 1');
    });

    test('The same text does not need to be wrapped.', () {
      const str = '0123456789';
      final measureTextbox =
          Textbox(str, {'fontSize': 20, 'splitByGrapheme': false});
      final newTextbox = Textbox(str, {
        'width': measureTextbox.width,
        'fontSize': 20,
        'splitByGrapheme': true,
      });
      expect(newTextbox.textLines.length, measureTextbox.textLines.length,
          reason: 'The same text is not wrapped');
    });
  });
}

const Map<String, Object?> _snapshots = {
  "fromObject 1": {
    "angle": 0,
    "backgroundColor": "",
    "charSpacing": 0,
    "direction": "ltr",
    "fill": "rgb(0,0,0)",
    "fillRule": "nonzero",
    "flipX": false,
    "flipY": false,
    "fontFamily": "Times New Roman",
    "fontSize": 40,
    "fontStyle": "normal",
    "fontWeight": "normal",
    "globalCompositeOperation": "source-over",
    "height": 254.93,
    "left": 0,
    "lineHeight": 1.16,
    "linethrough": false,
    "minWidth": 20,
    "opacity": 1,
    "originX": "center",
    "originY": "center",
    "overline": false,
    "paintFirst": "fill",
    "path": null,
    "pathAlign": "baseline",
    "pathSide": "left",
    "pathStartOffset": 0,
    "scaleX": 1,
    "scaleY": 1,
    "shadow": null,
    "skewX": 0,
    "skewY": 0,
    "splitByGrapheme": false,
    "stroke": null,
    "strokeDashArray": null,
    "strokeDashOffset": 0,
    "strokeLineCap": "butt",
    "strokeLineJoin": "miter",
    "strokeMiterLimit": 4,
    "strokeUniform": false,
    "strokeWidth": 1,
    "styles": [],
    "text": "The quick \nbrown \nfox",
    "textAlign": "left",
    "textBackgroundColor": "",
    "textDecorationThickness": 66.667,
    "top": 0,
    "type": "Textbox",
    "underline": false,
    "visible": true,
    "width": 102.21
  },
  "fromObject 2": {
    "height": 254.93,
    "left": 0,
    "styles": [],
    "text": "The quick \nbrown \nfox",
    "top": 0,
    "type": "Textbox",
    "width": 102.21
  },
  "stylesToArray edge case 1": [
    {
      "end": 10,
      "start": 5,
      "style": {"fill": "red"}
    },
    {
      "end": 17,
      "start": 16,
      "style": {"fill": "red"}
    }
  ],
  "toObject with styles 1": {
    "angle": 0,
    "backgroundColor": "",
    "charSpacing": 0,
    "direction": "ltr",
    "fill": "rgb(0,0,0)",
    "fillRule": "nonzero",
    "flipX": false,
    "flipY": false,
    "fontFamily": "Times New Roman",
    "fontSize": 40,
    "fontStyle": "normal",
    "fontWeight": "normal",
    "globalCompositeOperation": "source-over",
    "height": 202.5,
    "left": 0,
    "lineHeight": 1.16,
    "linethrough": false,
    "minWidth": 20,
    "opacity": 1,
    "originX": "center",
    "originY": "center",
    "overline": false,
    "paintFirst": "fill",
    "path": null,
    "pathAlign": "baseline",
    "pathSide": "left",
    "pathStartOffset": 0,
    "scaleX": 1,
    "scaleY": 1,
    "shadow": null,
    "skewX": 0,
    "skewY": 0,
    "splitByGrapheme": false,
    "stroke": null,
    "strokeDashArray": null,
    "strokeDashOffset": 0,
    "strokeLineCap": "butt",
    "strokeLineJoin": "miter",
    "strokeMiterLimit": 4,
    "strokeUniform": false,
    "strokeWidth": 1,
    "styles": [
      {
        "end": 9,
        "start": 5,
        "style": {"fill": "red"}
      },
      {
        "end": 18,
        "start": 13,
        "style": {"underline": true}
      }
    ],
    "text": "The quick \nbrown \nfox",
    "textAlign": "left",
    "textBackgroundColor": "",
    "textDecorationThickness": 66.667,
    "top": 0,
    "type": "Textbox",
    "underline": false,
    "visible": true,
    "width": 120
  },
};
