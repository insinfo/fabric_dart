// Port of fabric.js `src/shapes/Text/Text.spec.ts` and `StyledText.spec.ts`
// (logic-oriented subset: styles, font declaration, splitting, offsets,
// SVG span styles, serialization).
@TestOn('browser')
library;

import 'package:fabric_dart/src/cache.dart';
import 'package:fabric_dart/src/config.dart';
import 'package:fabric_dart/src/shapes/i_text/i_text.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:fabric_dart/src/shapes/path.dart';
import 'package:fabric_dart/src/shapes/text/styled_text.dart';
import 'package:fabric_dart/src/shapes/text/text.dart';
import 'package:fabric_dart/src/shapes/textbox.dart';
import 'package:fabric_dart/src/util/lang_string.dart';
import 'package:test/test.dart';

FabricText createTextObject() => FabricText('x');

void main() {
  tearDown(() {
    config.restoreDefaults();
  });

  group('StyledText setSelectionStyles', () {
    test('will set properties at the correct position', () {
      final text = FabricText('Hello', {
        'styles': {
          0: {
            0: {'fontSize': 33, 'fill': 'blue', 'deltaY': 44},
          },
        },
      });
      final styles = text.getSelectionStyles(0, 2);
      final style1 = styles[0], style2 = styles[1];
      expect(style1['fontSize'], 33);
      expect(style1['deltaY'], 44);
      expect(style1['fill'], 'blue');
      expect(style2, equals({}));
      text.setSelectionStyles({'fontSize': null, 'deltaY': 0}, 0, 2);
      final after = text.getSelectionStyles(0, 2);
      expect(after[0].containsKey('fontSize'), isFalse);
      expect(after[0]['deltaY'], 0);
      expect(after[0]['fill'], 'blue');
      expect(after[1], equals({'deltaY': 0}));
    });
  });

  group('StyledText toObject', () {
    test('Will serialize text with graphemes in mind', () {
      final text = FabricText('🤩🤩\nHello', {
        'styles': {
          1: {
            0: {'fontSize': 40},
          },
        },
      });
      final serializedStyles = text.toObject()['styles'] as List;
      expect(
          serializedStyles,
          equals([
            {
              'start': 2,
              'end': 3,
              'style': {'fontSize': 40},
            },
          ]));
      expect((serializedStyles[0] as Map)['start'],
          graphemeSplit(text.textLines[0]).length);
    });

    test('styles from JSON with string keys', () {
      final text = FabricText('ab', {
        'styles': {
          '0': {
            '1': {'fill': 'red'},
          },
        },
      });
      expect(text.styles[0]![1], equals({'fill': 'red'}));
    });
  });

  group('FabricText', () {
    test('fromObject', () async {
      final text = await FabricText.fromObject({'text': 'text'});
      expect(text.toObject(), equals(FabricText('text').toObject()));
    });

    test('constructor', () {
      final text = createTextObject();
      expect(text, isA<FabricText>());
      expect(text, isA<FabricObject>());
      expect(FabricText.classType, 'Text');
      expect(text.get('text'), 'x');
    });

    test('toString', () {
      expect(createTextObject().toString(),
          '#<Text (1): { "text": "x", "fontFamily": "Times New Roman" }>');
    });

    test('_getFontDeclaration', () {
      final text = createTextObject();
      expect(
          text.$getFontDeclaration(), 'normal normal 40px "Times New Roman"');
      text.fontFamily = '"Times New Roman"';
      expect(
          text.$getFontDeclaration(), 'normal normal 40px "Times New Roman"');
      text.fontFamily = "'Times New Roman'";
      expect(
          text.$getFontDeclaration(), "normal normal 40px 'Times New Roman'");
      expect(text.$getFontDeclaration({'fontFamily': 'Arial'}),
          'normal normal 40px "Arial"');
    });

    test('_getFontDeclaration with coma', () {
      final text = createTextObject();
      text.fontFamily = 'Arial, sans-serif';
      expect(
          text.$getFontDeclaration(), 'normal normal 40px Arial, sans-serif');
    });

    for (final fontName in FabricText.genericFonts) {
      test('_getFontDeclaration with genericFont: $fontName', () {
        final text = createTextObject();
        text.fontFamily = fontName;
        expect(text.$getFontDeclaration(), 'normal normal 40px $fontName');
        text.fontFamily = fontName.toUpperCase();
        expect(text.$getFontDeclaration(),
            'normal normal 40px ${fontName.toUpperCase()}');
      });
    }

    test('complexity', () {
      expect(createTextObject().complexity(), 1);
    });

    test('set', () {
      final text = createTextObject();
      expect(identical(text.set('text', 'bar'), text), isTrue);
      text.set({'left': 1234, 'top': 2345, 'angle': 55});
      expect(text.get('left'), 1234);
      expect(text.get('top'), 2345);
      expect(text.get('angle'), 55);
    });

    test('set text recomputes dimensions', () {
      final text = FabricText('x');
      final w1 = text.width;
      text.set('text', 'xx');
      expect(text.width, closeTo(w1 * 2, 0.5));
    });

    test('lineHeight with single line', () {
      final text = createTextObject();
      text.text = 'text with one line';
      text.lineHeight = 2;
      text.initDimensions();
      final height = text.height;
      text.lineHeight = 0.5;
      text.initDimensions();
      expect(text.height, height);
    });

    test('lineHeight with multi line', () {
      final text = createTextObject();
      text.text = 'text with\ntwo lines';
      text.lineHeight = 0.1;
      text.initDimensions();
      expect(text.height > text.fontSize * text.$fontSizeMult, isTrue);
    });

    test('set with "hash"', () {
      final text = createTextObject();
      text.set({'opacity': 0.123, 'fill': 'red', 'fontFamily': 'blah'});
      expect(text.opacity, 0.123);
      expect(text.fill, 'red');
      expect(text.fontFamily, 'blah');
    });

    test('dimensions without text', () {
      expect(FabricText('').width, 2);
    });

    test('setting fontFamily', () {
      final text = FabricText('x');
      text.set('fontFamily', 'foobar');
      expect(text.get('fontFamily'), 'foobar');
      text.set('fontFamily', '"Arial Black", Arial');
      expect(text.get('fontFamily'), '"Arial Black", Arial');
    });

    test('text styleHas', () {
      final text = FabricText('xxxxxx\nx y');
      text.styles = {};
      expect(text.styleHas('stroke'), isFalse);
      text.styles = {
        1: {
          0: {'stroke': 'red'}
        }
      };
      expect(text.styleHas('stroke'), isTrue);
    });

    test('text cleanStyle', () {
      final text = FabricText('xxxxxx\nx y');
      text.styles = {
        1: {
          0: {'stroke': 'red'}
        }
      };
      text.stroke = 'red';
      text.cleanStyle('stroke');
      expect(text.styles[1], isNull);

      text.styles = {
        1: {
          0: {'stroke': 'blue'}
        }
      };
      text.stroke = 'red';
      text.cleanStyle('stroke');
      expect(text.styles[1]![0]!['stroke'], 'blue');
    });

    test('text cleanStyle with different sub styles styles', () {
      final text = FabricText('xxxxxx\nx y');
      text.styles = {
        1: {
          0: {'fill': 'red'},
          1: {'stroke': 'red'},
          2: {'stroke': 'blue'},
        },
      };
      text.stroke = 'red';
      text.cleanStyle('stroke');
      expect(text.stroke, 'red');
      expect(text.styles[1]![0]!['fill'], 'red');
      expect(text.styles[1]![0]!['stroke'], isNull);
      expect(text.styles[1]![1], isNull);
      expect(text.styles[1]![2]!['stroke'], 'blue');
    });

    test('text cleanStyle with undefined and set styles', () {
      final text = FabricText('xxxxxx\nx y');
      text.styles = {
        1: {
          1: {'stroke': 'red'},
          3: {'stroke': 'red'},
        },
      };
      text.stroke = 'red';
      text.cleanStyle('stroke');
      expect(text.stroke, 'red');
      expect(text.styles[1], isNull);
    });

    test('text cleanStyle with empty styles', () {
      final text = FabricText('xxxxxx\nx y');
      text.styles = {
        1: {0: {}, 1: {}},
        2: {},
        3: {4: {}},
      };
      text.cleanStyle('any');
      expect(text.styles[1], isNull);
      expect(text.styles[2], isNull);
      expect(text.styles[3], isNull);
    });

    test('text cleanStyle with full style', () {
      final text = FabricText('xxx');
      text.styles = {
        0: {
          0: {'fill': 'blue'},
          1: {'fill': 'blue'},
          2: {'fill': 'blue'},
        },
      };
      text.fill = 'black';
      text.cleanStyle('fill');
      expect(text.fill, 'blue');
      expect(text.styles[0], isNull);
    });

    test('text cleanStyle with no relevant style', () {
      final text = FabricText('xxx');
      text.styles = {
        0: {
          0: {'other': 'value1'},
          1: {'other': 'value2'},
          2: {'other': 'value3'},
        },
      };
      text.fill = 'black';
      text.cleanStyle('fill');
      expect(text.fill, 'black');
      expect(text.styles[0]![0]!['other'], 'value1');
      expect(text.styles[0]![1]!['other'], 'value2');
      expect(text.styles[0]![2]!['other'], 'value3');
    });

    test('text removeStyle with some style', () {
      final text = FabricText('xxx');
      text.styles = {
        0: {
          0: {'stroke': 'black', 'fill': 'blue'},
          1: {'fill': 'blue'},
          2: {'fill': 'blue'},
        },
      };
      text.fill = 'red';
      text.removeStyle('fill');
      expect(text.fill, 'red');
      expect(text.styles[0]![0]!['stroke'], 'black');
      expect(text.styles[0]![0]!['fill'], isNull);

      text.styles = {
        0: {
          0: {'fill': 'blue'},
          1: {'fill': 'blue'},
          2: {'fill': 'blue'},
        },
      };
      text.removeStyle('fill');
      expect(text.styles[0], isNull);
    });

    test('text toObject removes empty style object', () {
      final text = FabricText('xxx');
      text.styles = {
        0: {0: {}}
      };
      expect(text.toObject()['styles'], equals([]));
    });

    test(
        'text toObject can handle style objects with only a textBackgroundColor property',
        () {
      final text = FabricText('xxx');
      text.styles = {
        0: {
          0: {'textBackgroundColor': 'blue'}
        }
      };
      expect(
          text.toObject()['styles'],
          equals([
            {
              'start': 0,
              'end': 1,
              'style': {'textBackgroundColor': 'blue'},
            }
          ]));
    });

    test('getFontCache is case insensitive', () {
      final text =
          FabricText('xxx', {'fontWeight': 'BOld', 'fontStyle': 'NormaL'});
      final text2 =
          FabricText('xxx', {'fontWeight': 'bOLd', 'fontStyle': 'nORMAl'});
      final c1 = cache.getFontCache(text.getCompleteStyleDeclaration(0, 0));
      final c2 = cache.getFontCache(text2.getCompleteStyleDeclaration(0, 0));
      expect(identical(c1, c2), isTrue);
    });

    Map<int, Map<int, Map<String, dynamic>>> sampleStyles() => {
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
          FabricText('test foo bar-baz\nqux', {'styles': sampleStyles()});
      expect(iText.getSelectionStyles(0), equals([]));
    });

    test('getSelectionStyles with 2 args', () {
      final iText =
          FabricText('test foo bar-baz\nqux', {'styles': sampleStyles()});
      expect(
          iText.getSelectionStyles(0, 5),
          equals([
            {'textDecoration': 'underline'},
            {},
            {'textDecoration': 'overline'},
            {},
            {'textBackgroundColor': '#ffc'},
          ]));
      expect(iText.getSelectionStyles(2, 2), equals([]));
    });

    test('setSelectionStyles', () {
      final iText = FabricText('test foo bar-baz\nqux', {
        'styles': {
          0: {
            0: {'fill': '#112233'},
            2: {'stroke': '#223344'},
          },
        },
      });
      iText.setSelectionStyles({'fill': 'red', 'stroke': 'yellow'}, 0);
      expect(iText.styles[0]![0], equals({'fill': '#112233'}));
      iText.setSelectionStyles({'fill': 'red', 'stroke': 'yellow'}, 0, 1);
      expect(iText.styles[0]![0], equals({'fill': 'red', 'stroke': 'yellow'}));
      iText.setSelectionStyles({'fill': '#998877', 'stroke': 'yellow'}, 2, 3);
      expect(
          iText.styles[0]![2], equals({'fill': '#998877', 'stroke': 'yellow'}));
    });

    test('getStyleAtPosition', () {
      final iText =
          FabricText('test foo bar-baz\nqux', {'styles': sampleStyles()});
      expect(
          iText.getStyleAtPosition(2), equals({'textDecoration': 'overline'}));
      expect(iText.getStyleAtPosition(1), equals({}));
      expect(iText.getStyleAtPosition(18), equals({'fill': 'green'}));
    });

    test('getStyleAtPosition complete', () {
      final iText = FabricText('test foo bar-baz\nqux', {
        'styles': {
          0: {
            0: {'underline': true},
            2: {'overline': true},
            4: {'textBackgroundColor': '#ffc'},
          },
          1: {
            0: {'fill': 'red'},
            1: {'fill': 'green'},
            2: {'fill': 'blue'},
          },
        },
      });
      Map<String, dynamic> expected(bool underline, bool overline) => {
            'stroke': null,
            'strokeWidth': 1,
            'fill': 'rgb(0,0,0)',
            'fontFamily': 'Times New Roman',
            'fontSize': 40,
            'fontWeight': 'normal',
            'fontStyle': 'normal',
            'underline': underline,
            'overline': overline,
            'linethrough': false,
            'textBackgroundColor': '',
            'deltaY': 0,
            'textDecorationThickness': 66.667,
            'textDecorationColor': null,
          };
      expect(iText.getStyleAtPosition(0, true), equals(expected(true, false)));
      expect(iText.getStyleAtPosition(2, true), equals(expected(false, true)));
    });

    test('getSvgSpanStyles produces correct output', () {
      final iText = IText('test foo bar-baz');
      final styleString = iText.getSvgSpanStyles({
        'fill': 'red',
        'strokeWidth': 30,
        'fontFamily': 'Verdana',
        'fontSize': 25,
      });
      expect(styleString,
          "stroke-width: 30; font-family: 'Verdana'; font-size: 25px; fill: rgb(255,0,0); ");
    });

    test('getSvgSpanStyles includes textDecorationColor', () {
      final iText = IText('test foo bar-baz',
          {'underline': true, 'textDecorationColor': 'blue'});
      expect(iText.getSvgSpanStyles({'fill': 'red', 'underline': true}),
          contains('text-decoration-color: blue;'));
    });

    test('getSvgSpanStyles produces correct output with useWhiteSpace', () {
      final iText = IText('test foo bar-baz');
      final styleString = iText.getSvgSpanStyles({
        'fill': 'red',
        'strokeWidth': 30,
        'fontFamily': 'Verdana',
        'fontSize': 25,
      }, true);
      expect(styleString,
          "stroke-width: 30; font-family: 'Verdana'; font-size: 25px; fill: rgb(255,0,0); white-space: pre; ");
    });

    test('getSvgSpanStyles drops unsafe style declarations', () {
      final iText = IText(
          'test foo bar-baz', {'textDecorationColor': 'blue; fill:url(#x)'});
      final styleString = iText.getSvgSpanStyles({
        'fill': 'red; stroke:url(javascript:alert(1))',
        'strokeWidth': '30; opacity:0',
        'fontFamily': 'Verdana; font-size:999px',
        'fontSize': '25; opacity:0',
        'fontStyle': 'italic; fill:url(#x)',
        'fontWeight': 'bold; fill:url(#x)',
        'underline': true,
        'textDecorationColor': 'green; fill:url(#x)',
      });
      expect(styleString, contains('fill: rgb(0,0,0); '));
      expect(styleString, isNot(contains('stroke-width: 30;')));
      expect(styleString, isNot(contains('font-family:')));
      expect(styleString, isNot(contains('font-size: 25px;')));
      expect(styleString, isNot(contains('font-style:')));
      expect(styleString, isNot(contains('font-weight:')));
      expect(styleString, isNot(contains('text-decoration-color:')));
      expect(styleString, isNot(contains('javascript:')));
    });

    test('allows subclasses to override SVG text decoration', () {
      final text = _UnderlinedText('test');
      expect(
          text.getSvgSpanStyles({}), contains('text-decoration: underline;'));
    });

    test('getSvgTextDecoration', () {
      final iText = IText('test foo bar-baz');
      expect(iText.getSvgTextDecoration({'overline': true}), 'overline');
      expect(iText.getSvgTextDecoration({'overline': true, 'underline': true}),
          'overline underline');
      expect(
          iText.getSvgTextDecoration(
              {'overline': true, 'underline': true, 'linethrough': true}),
          'overline underline line-through');
    });

    test('getHeightOfLine measures height of a line', () {
      final text = FabricText('xxx\n');
      final height1 = text.getHeightOfLine(0);
      final height2 = text.getHeightOfLine(1);
      expect(height1.round(), 52);
      expect(height2.round(), 52);
      expect(height1, height2);
    });

    test('_measureChar handles 0 width chars', () {
      cache.clearFontCache();
      const zwc = '​';
      final text = FabricText('');
      final style = text.getCompleteStyleDeclaration(0, 0);
      final box = text.$measureChar('a', style, zwc, style);
      final box2 = text.$measureChar('a', style, zwc, style);
      expect(
          cache.charWidthsCache[text.fontFamily.toLowerCase()]?['normal_normal']
              ?[zwc],
          0);
      expect(box.kernedWidth, box2.kernedWidth);
    });

    test('measuring a single char', () {
      cache.clearFontCache();
      final text = FabricText('');
      final style = text.getCompleteStyleDeclaration(0, 0);
      final m1 = text.$measureChar('a', style, '', style);
      final m2 = text.$measureChar('a', style, '', style);
      expect(m1.width, m2.width);
      expect(m1.kernedWidth, m2.kernedWidth);
      final keys = cache
          .charWidthsCache[text.fontFamily.toLowerCase()]?['normal_normal']
          ?.keys
          .toList();
      expect(keys, equals(['a']));
    });

    test('splits into lines', () {
      final text = FabricText('test foo bar-baz\nqux');
      final info = text.$splitTextIntoLines(text.text);
      expect(info.lines, equals(['test foo bar-baz', 'qux']));
      expect(
          info.graphemeLines,
          equals([
            'test foo bar-baz'.split(''),
            'qux'.split(''),
          ]));
      expect(info.graphemeText, equals('test foo bar-baz\nqux'.split('')));
      expect(info.$unwrappedLines, equals(info.graphemeLines));
    });

    test('_deleteStyleDeclaration', () {
      final text = FabricText('aaa aaq ggg gg oee eee', {
        'styles': {
          0: {
            for (var i = 0; i <= 16; i++) i: {'fontSize': 4}
          },
        },
        'width': 5,
      });
      text.$deleteStyleDeclaration(0, 10);
      expect(text.styles[0]![10], isNull);
    });

    test('_setStyleDeclaration', () {
      final text = FabricText('aaa aaq ggg gg oee eee', {
        'styles': {
          0: {
            for (var i = 0; i <= 16; i++) i: {'fontSize': 4}
          },
        },
        'width': 5,
      });
      final newStyle = <String, dynamic>{'fontSize': 10};
      text.$setStyleDeclaration(0, 10, newStyle);
      expect(identical(text.styles[0]![10], newStyle), isTrue);
    });

    test('styleHas (textbox)', () {
      final textbox = Textbox('aaa\naaq ggg gg oee eee', {
        'styles': {
          0: {
            0: {'fontSize': 4},
            1: {'fontSize': 4},
            2: {'fontSize': 4},
          },
          1: {
            0: {'fontFamily': 'Arial'},
            1: {'fontFamily': 'Arial'},
            2: {'fontFamily': 'Arial'},
          },
        },
        'width': 5,
      });
      expect(textbox.styleHas('fontSize'), isTrue);
      expect(textbox.styleHas('fontSize', 0), isTrue);
      expect(textbox.styleHas('fontSize', 1), isFalse);
      expect(textbox.styleHas('fontFamily'), isTrue);
      expect(textbox.styleHas('fontFamily', 0), isFalse);
      expect(textbox.styleHas('fontFamily', 1), isTrue);
    });

    test('text with a path', () {
      final text = FabricText('a', {'path': Path('M0 0 h 100 v 100 h -100 z')});
      expect(text.path, isNotNull);
      expect(text.path!.segmentsInfo, isNotNull);
      expect(text.width, 100);
      expect(text.height, 100);
      expect(text.toObject()['path'], isNotNull);
    });

    test('text with a path fromObject', () async {
      final text = FabricText('a', {'path': Path('M0 0 h 100 v 100 h -100 z')});
      final toObject = text.toObject();
      final text2 = await FabricText.fromObject(toObject);
      expect(text2.path, isA<Path>());
      expect(toObject['path'], isNotNull);
    });

    test('cacheProperties for text', () {
      expect(FabricText.cacheProperties.join('-'),
          'fill-stroke-strokeWidth-strokeDashArray-width-height-paintFirst-strokeUniform-strokeLineCap-strokeDashOffset-strokeLineJoin-strokeMiterLimit-backgroundColor-clipPath-fontSize-fontWeight-fontFamily-fontStyle-lineHeight-text-charSpacing-textAlign-styles-path-pathStartOffset-pathSide-pathAlign-underline-overline-linethrough-textBackgroundColor-direction-textDecorationThickness-textDecorationColor');
    });

    test('_getLineLeftOffset', () {
      final text = FabricText('long line of text\nshort');
      final diff = text.width - text.getLineWidth(1);
      expect(text.$getLineLeftOffset(1), 0);
      text.textAlign = 'right';
      expect(text.$getLineLeftOffset(1), closeTo(diff, 1e-9));
      text.textAlign = 'center';
      expect(text.$getLineLeftOffset(1), closeTo(diff / 2, 1e-9));
      text.textAlign = 'justify';
      expect(text.$getLineLeftOffset(1), 0);
      text.textAlign = 'justify-center';
      expect(text.$getLineLeftOffset(0), 0);
      expect(text.$getLineLeftOffset(1), closeTo(diff / 2, 1e-9));
      text.textAlign = 'justify-left';
      expect(text.$getLineLeftOffset(0), 0);
      expect(text.$getLineLeftOffset(1), 0);
      text.textAlign = 'justify-right';
      expect(text.$getLineLeftOffset(0), 0);
      expect(text.$getLineLeftOffset(1), closeTo(diff, 1e-9));
    });

    test('_getLineLeftOffset with direction rtl', () {
      final text = FabricText('long line of text\nshort');
      final diff = text.width - text.getLineWidth(1);
      text.direction = 'rtl';
      expect(text.$getLineLeftOffset(1), closeTo(-diff, 1e-9));
      text.textAlign = 'right';
      expect(text.$getLineLeftOffset(1), 0);
      text.textAlign = 'center';
      expect(text.$getLineLeftOffset(1), closeTo(-diff / 2, 1e-9));
      text.textAlign = 'justify';
      expect(text.$getLineLeftOffset(1), 0);
      text.textAlign = 'justify-center';
      expect(text.$getLineLeftOffset(0), 0);
      expect(text.$getLineLeftOffset(1), closeTo(-diff / 2, 1e-9));
      text.textAlign = 'justify-left';
      expect(text.$getLineLeftOffset(0), 0);
      expect(text.$getLineLeftOffset(1), closeTo(-diff, 1e-9));
      text.textAlign = 'justify-right';
      expect(text.$getLineLeftOffset(0), 0);
      expect(text.$getLineLeftOffset(1), 0);
    });

    test('subscript/superscript', () async {
      final text = await FabricText.fromObject({
        'text': 'xxxxxx',
        'styles': [
          {'stroke': 'black', 'fill': 'blue'},
          {'fill': 'blue'},
          {'fontSize': 4, 'deltaY': 20},
          {'stroke': 'black', 'fill': 'blue'},
          {'fill': 'blue'},
          {'fontSize': 4, 'deltaY': 20},
        ]
            .asMap()
            .entries
            .map((e) => {'style': e.value, 'start': e.key, 'end': e.key + 1})
            .toList(),
      });
      text.setSuperscript(1, 2);
      text.setSuperscript(2, 3);
      text.setSubscript(3, 4);
      text.setSubscript(4, 5);
      final styles = text.toObject()['styles'] as List;
      // values from the vitest snapshot
      expect(styles[1]['style']['fontSize'], closeTo(24, 1e-9));
      expect(styles[1]['style']['deltaY'], closeTo(-14, 1e-9));
      expect(styles[2]['style']['fontSize'], closeTo(2.4, 1e-9));
      expect(styles[2]['style']['deltaY'], closeTo(18.6, 1e-9));
      expect(styles[3]['style']['fontSize'], closeTo(24, 1e-9));
      expect(styles[3]['style']['deltaY'], closeTo(4.4, 1e-9));
      expect(styles[4]['style']['fontSize'], closeTo(24, 1e-9));
      expect(styles[4]['style']['deltaY'], closeTo(4.4, 1e-9));
    });

    test('get2DCursorLocation', () {
      final text = FabricText('test foo bar-baz\nqux');
      expect(text.get2DCursorLocation(0),
          CursorLocation(lineIndex: 0, charIndex: 0));
      expect(text.get2DCursorLocation(17),
          CursorLocation(lineIndex: 1, charIndex: 0));
      expect(text.get2DCursorLocation(100),
          CursorLocation(lineIndex: 1, charIndex: 3));
    });

    test('toSVG produces tspans', () {
      final text = FabricText('xy', {
        'styles': {
          0: {
            1: {'fill': 'red'}
          }
        }
      });
      final svg = text.toSVG();
      expect(svg, contains('<text xml:space="preserve" '));
      expect(svg, contains('font-family="Times New Roman"'));
      expect(svg, contains('font-size="40"'));
      expect('<tspan'.allMatches(svg).length, 2);
      expect(svg, contains('fill: rgb(255,0,0);'));
    });
  });
}

class _UnderlinedText extends IText {
  _UnderlinedText(super.text);

  @override
  String getSvgTextDecoration(Map<String, dynamic> style) => 'underline';
}
