// Port of fabric.js `src/shapes/Textbox.spec.ts` (logic-oriented subset:
// wrapping, style map, line splitting, cursor location). Canvas mouse
// interaction tests (mr/ml corner resize) are not ported here.
@TestOn('browser')
library;

import 'package:fabric_dart/src/shapes/i_text/i_text.dart';
import 'package:fabric_dart/src/shapes/text/text.dart';
import 'package:fabric_dart/src/shapes/textbox.dart';
import 'package:fabric_dart/src/util/misc/text_styles.dart';
import 'package:test/test.dart';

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
    test('fromObject', () async {
      final textbox =
          await Textbox.fromObject({'text': 'The quick \nbrown \nfox'});
      expect(textbox, isA<Textbox>());
      expect(textbox.text, 'The quick \nbrown \nfox');
      final obj = textbox.toObject();
      expect(obj['type'], 'Textbox');
      expect(obj['minWidth'], 20);
      expect(obj['splitByGrapheme'], false);
      expect(obj['styles'], equals([]));
    });

    test('toObject with styles', () {
      final textbox = Textbox('The quick \nbrown \nfox',
          {'width': 120, 'styles': _wrappedStyles()});
      expect(
          textbox.toObject()['styles'],
          equals([
            {
              'start': 5,
              'end': 9,
              'style': {'fill': 'red'},
            },
            {
              'start': 13,
              'end': 18,
              'style': {'underline': true},
            },
          ]));
    });

    test('fromObject with styles', () async {
      final textbox = Textbox('The quick \nbrown \nfox',
          {'width': 120, 'styles': _wrappedStyles()});
      final textbox2 = await Textbox.fromObject(textbox.toObject());
      expect(textbox2.toObject(), equals(textbox.toObject()));
      expect(identical(textbox2.styles, textbox.styles), isFalse);
      for (final a in textbox2.styles.keys) {
        for (final b in textbox2.styles[a]!.keys) {
          expect(identical(textbox2.styles[a]![b], textbox.styles[a]![b]),
              isFalse);
          expect(textbox2.styles[a]![b], equals(textbox.styles[a]![b]));
        }
      }
    });

    test('constructor', () {
      final textbox = Textbox('test');
      expect(textbox, isA<Textbox>());
      expect(textbox, isA<IText>());
      expect(textbox, isA<FabricText>());
    });

    test('constructor with width', () {
      expect(Textbox('test', {'width': 400}).width, 400);
    });

    test('constructor with width too small', () {
      final textbox = Textbox('test', {'width': 5});
      // the width grows to the largest word
      expect(textbox.width, greaterThan(5));
      expect(textbox.width, textbox.dynamicMinWidth);
    });

    test('initial properties', () {
      final textbox = Textbox('test');
      expect(textbox.text, 'test');
      expect(Textbox.classType, 'Textbox');
      expect(textbox.styles, equals({}));
      expect(Textbox.textLayoutProperties, contains('width'));
    });

    test('isEndOfWrapping', () {
      final textbox = Textbox('a q o m s g\np q r s t w', {'width': 70});
      expect(textbox.textLines.length, 6);
      expect(textbox.isEndOfWrapping(0), isFalse);
      expect(textbox.isEndOfWrapping(1), isFalse);
      expect(textbox.isEndOfWrapping(2), isTrue);
      expect(textbox.isEndOfWrapping(3), isFalse);
      expect(textbox.isEndOfWrapping(4), isFalse);
      expect(textbox.isEndOfWrapping(5), isTrue);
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
          }));
      expect(
          textbox.styles[4],
          equals({
            0: {'fontSize': 4}
          }));
      expect(
          textbox.styles[5],
          equals({
            0: {'fontSize': 4}
          }));
      textbox.$removeExtraneousStyles();
      expect(textbox.styles[2], isNull);
      expect(textbox.styles[3], isNull);
      expect(textbox.styles[4], isNull);
      expect(textbox.styles[5], isNull);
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
      expect(textbox.$textLines.length, 2);
      expect(textbox.$unwrappedTextLines.length, 1);
      expect(textbox.isEmptyStyles(), isFalse);
      expect(textbox.isEmptyStyles(0), isFalse);
      expect(textbox.isEmptyStyles(1), isTrue);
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

    test('isEmptyStyles does not crash on empty styles', () {
      final textbox = Textbox('x x', {'width': 5});
      textbox.styles = {};
      expect(textbox.$textLines.length, 2);
      expect(textbox.$unwrappedTextLines.length, 1);
      expect(textbox.isEmptyStyles(1), isTrue);
      expect(textbox.isEmptyStyles(), isTrue);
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
      expect(textbox.$textLines.length, 7);
      expect(textbox.$unwrappedTextLines.length, 2);
      expect(textbox.isEmptyStyles(), isFalse);
      expect(textbox.isEmptyStyles(0), isFalse);
      expect(textbox.isEmptyStyles(1), isTrue);
      expect(textbox.isEmptyStyles(2), isTrue);
      expect(textbox.isEmptyStyles(3), isFalse);
      expect(textbox.isEmptyStyles(4), isTrue);
      expect(textbox.isEmptyStyles(5), isTrue);
      expect(textbox.isEmptyStyles(6), isFalse);
    });

    test('wrapping with charspacing', () {
      final textbox = Textbox('xa xb xc xd xe ya yb id', {'width': 190});
      expect(textbox.textLines[0], 'xa xb xc xd');
      textbox.charSpacing = 100;
      textbox.initDimensions();
      expect(textbox.textLines[0], 'xa xb xc');
      textbox.charSpacing = 300;
      textbox.initDimensions();
      expect(textbox.textLines[0], 'xa xb');
      textbox.charSpacing = 800;
      textbox.initDimensions();
      expect(textbox.textLines[0], 'xa');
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
      expect(textbox.textLines, equals(['xaxbx', 'cxdeyay', 'bid']));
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
          textbox.textLines, equals(['xaxbxc', 'xdeyayb', 'id', 'sdgjhgsdg']));
    });

    test('wrapping with charspacing and splitByGrapheme positive', () {
      final textbox = Textbox('xaxbxcxdeyaybid',
          {'width': 190, 'splitByGrapheme': true, 'charSpacing': 400});
      expect(textbox.textLines, equals(['xaxbx', 'cxdey', 'aybid']));
    });

    test('wrapping with charspacing and splitByGrapheme negative', () {
      final textbox = Textbox('xaxbxcxdeyaybid',
          {'width': 190, 'splitByGrapheme': true, 'charSpacing': -100});
      expect(textbox.textLines, equals(['xaxbxcxdeyay', 'bid']));
    });

    test('Measure words', () {
      final textbox = Textbox('word word\nword\nword', {'width': 300});
      final data = textbox.getGraphemeDataForRender(textbox.textLines);
      final w = data.largestWordWidth;
      expect(
          data.wordsData[0].map((e) => e.word).toList(),
          equals([
            ['w', 'o', 'r', 'd'],
            ['w', 'o', 'r', 'd']
          ]));
      expect(data.wordsData[0].map((e) => e.width).toList(), equals([w, w]));
      expect(data.wordsData[1].map((e) => e.width).toList(), equals([w]));
      expect(w.round(), 82);
    });

    test('Measure words with styles', () {
      final textbox = Textbox('word word\nword\nword', {'width': 300});
      textbox.styles = {
        0: {
          for (var i = 5; i <= 8; i++) i: {'fontSize': 100}
        },
        2: {
          for (var i = 0; i <= 3; i++) i: {'fontSize': 200}
        },
      };
      final data = textbox.getGraphemeDataForRender(textbox.textLines);
      expect(data.wordsData[0][0].width.round(), 82);
      expect(data.wordsData[0][1].width.round(), 206);
      expect(data.wordsData[2][0].word, equals(['w', 'o', 'r', 'd']));
      expect(data.wordsData[2][0].width, data.largestWordWidth);
      expect(data.largestWordWidth.round(), 411);
    });

    test('wrapping with different things', () {
      final textbox = Textbox('xa xb\txc\rxd xe ya yb id', {'width': 16});
      expect(textbox.textLines.sublist(0, 7),
          equals(['xa', 'xb', 'xc', 'xd', 'xe', 'ya', 'yb']));
    });

    test('wrapping with splitByGrapheme', () {
      final textbox =
          Textbox('xaxbxcxdxeyaybid', {'width': 1, 'splitByGrapheme': true});
      expect(textbox.textLines.sublist(0, 6),
          equals(['x', 'a', 'x', 'b', 'x', 'c']));
    });

    test('wrapping with custom space', () {
      final textbox = Textbox('xa xb xc xd xe ya yb id', {'width': 2000});
      final wordsData =
          textbox.getGraphemeDataForRender(['xa xb xc xd xe ya yb id']);
      final line1 = textbox.$wrapLine(0, 100, wordsData, 0);
      expect(
          line1,
          equals([
            ['x', 'a', ' ', 'x', 'b'],
            ['x', 'c', ' ', 'x', 'd'],
            ['x', 'e', ' ', 'y', 'a'],
            ['y', 'b', ' ', 'i', 'd'],
          ]));
      expect(textbox.dynamicMinWidth, 40);
      final line2 = textbox.$wrapLine(0, 100, wordsData, 50);
      expect(
          line2,
          equals([
            ['x', 'a'],
            ['x', 'b'],
            ['x', 'c'],
            ['x', 'd'],
            ['x', 'e'],
            ['y', 'a'],
            ['y', 'b'],
            ['i', 'd'],
          ]));
      expect(textbox.dynamicMinWidth, 90);
    });

    test('wrapping an empty line', () {
      final textbox = Textbox('', {'width': 10});
      final wordsData = textbox.getGraphemeDataForRender(['']);
      expect(textbox.$wrapLine(0, 100, wordsData, 0), equals([[]]));
      textbox.splitByGrapheme = true;
      expect(textbox.$wrapLine(0, 100, wordsData, 0), equals([[]]));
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

    test('get2DCursorLocation with splitByGrapheme', () {
      final iText = Textbox(
          'aaaaaaaaaaaaaaaaaaaaaaaa', {'width': 60, 'splitByGrapheme': true});
      var loc = iText.get2DCursorLocation();
      expect(loc.lineIndex, 0);
      expect(loc.charIndex, 0);
      iText.selectionStart = iText.selectionEnd = 4;
      loc = iText.get2DCursorLocation();
      expect(loc.lineIndex, 1);
      expect(loc.charIndex, 1);
      iText.selectionStart = iText.selectionEnd = 7;
      loc = iText.get2DCursorLocation();
      expect(loc.lineIndex, 2);
      expect(loc.charIndex, 1);
      iText.selectionStart = iText.selectionEnd = 14;
      loc = iText.get2DCursorLocation();
      expect(loc.lineIndex, 4);
      expect(loc.charIndex, 2);
    });

    void checkCursor(Textbox textbox, List<List<int>> cursor) {
      var loc = textbox.get2DCursorLocation();
      expect(loc.lineIndex, 0);
      expect(loc.charIndex, 0);
      for (final c in cursor) {
        textbox.selectionStart = textbox.selectionEnd = c[0];
        loc = textbox.get2DCursorLocation();
        expect(loc.lineIndex, c[1], reason: 'selection ${c[0]} line');
        expect(loc.charIndex, c[2], reason: 'selection ${c[0]} char');
      }
    }

    test('missingNewlineOffset with splitByGrapheme', () {
      final textbox = Textbox('aaa\naaaaaa\na\naaaaaaaaaaaa\n aaa',
          {'width': 80, 'splitByGrapheme': true});
      expect(textbox.textLines,
          equals(['aaa', 'aaaa', 'aa', 'a', 'aaaa', 'aaaa', 'aaaa', ' aaa']));
      final hardBreaks = [1, 0, 1, 1, 0, 0, 1, 1];
      for (var i = 0; i < hardBreaks.length; i++) {
        expect(textbox.missingNewlineOffset(i), hardBreaks[i]);
      }
      checkCursor(textbox, [
        [1, 0, 1],
        [4, 1, 0],
        [9, 2, 1],
        [11, 3, 0],
        [14, 4, 1],
        [20, 5, 3],
        [22, 6, 1],
        [29, 7, 3],
      ]);
    });

    test('missingNewlineOffset with normal split 1', () {
      final textbox =
          Textbox('aaa\naaaaaa\na\naaaaaaaaaaaa\n aaa', {'width': 80});
      expect(textbox.textLines,
          equals(['aaa', 'aaaaaa', 'a', 'aaaaaaaaaaaa', ' aaa']));
      for (var i = 0; i < 5; i++) {
        expect(textbox.missingNewlineOffset(i), 1);
      }
      checkCursor(textbox, [
        [1, 0, 1],
        [4, 1, 0],
        [12, 2, 1],
        [22, 3, 9],
        [28, 4, 2],
      ]);
    });

    test('missingNewlineOffset with normal split and short word', () {
      final textbox = Textbox(
          'aaa\naaaaaa          \na\naaaaaaa aaaaa\n aaa', {'width': 80});
      expect(
          textbox.textLines,
          equals(
              ['aaa', 'aaaaaa ', '        ', 'a', 'aaaaaaa', 'aaaaa', ' aaa']));
      for (var i = 0; i < 7; i++) {
        expect(textbox.missingNewlineOffset(i), 1);
      }
      checkCursor(textbox, [
        [1, 0, 1],
        [4, 1, 0],
        [13, 2, 1],
        [22, 3, 1],
        [29, 4, 6],
        [32, 5, 1],
        [38, 6, 1],
      ]);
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
      expect(textbox.$getLineStyle(0), isFalse);
      expect(textbox.$getLineStyle(1), isFalse);
      expect(textbox.$getLineStyle(4), isTrue);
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
        expect(textbox.$getLineStyle(i), isFalse);
      }
      expect(textbox.styles[0], isNull);
      textbox.$setLineStyle(0);
      for (var i = 0; i < 4; i++) {
        expect(textbox.$getLineStyle(i), isTrue);
      }
      expect(textbox.styles[0], equals({}));
    });

    Map<int, Map<String, dynamic>> charStyles(String text) => {
          for (var i = 0; i < text.length; i++) i: {'fontSize': 4}
        };

    test('_deleteStyleDeclaration', () {
      const text = 'aaa aaq ggg gg oee eee';
      final textbox = Textbox(text, {
        'styles': {0: charStyles(text)},
        'width': 5,
      });
      textbox.$deleteStyleDeclaration(2, 2);
      expect(textbox.styles[0]![10], isNull);
    });

    test('_setStyleDeclaration', () {
      const text = 'aaa aaq ggg gg oee eee';
      final textbox = Textbox(text, {
        'styles': {0: charStyles(text)},
        'width': 5,
      });
      final newStyle = <String, dynamic>{'fontSize': 10};
      textbox.$setStyleDeclaration(2, 2, newStyle);
      expect(identical(textbox.styles[0]![10], newStyle), isTrue);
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
      expect(textbox.styleHas('fontSize'), isTrue);
      expect(textbox.styleHas('fontSize', 0), isTrue);
      expect(textbox.styleHas('fontFamily'), isTrue);
      expect(textbox.styleHas('fontFamily', 1), isTrue);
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
      expect(newTextbox.textLines.length, measureTextbox.textLines.length);
    });
  });
}
