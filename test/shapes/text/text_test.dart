// Port of fabric.js `src/shapes/Text/Text.spec.ts`.
@TestOn('browser')
library;

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:fabric_dart/src/cache.dart';
import 'package:fabric_dart/src/config.dart';
import 'package:fabric_dart/src/env/index.dart';
import 'package:fabric_dart/src/shadow.dart';
import 'package:fabric_dart/src/shapes/group.dart';
import 'package:fabric_dart/src/shapes/i_text/i_text.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:fabric_dart/src/shapes/path.dart';
import 'package:fabric_dart/src/shapes/text/styled_text.dart';
import 'package:fabric_dart/src/shapes/text/text.dart';
import 'package:fabric_dart/src/shapes/textbox.dart';
import 'package:fabric_dart/src/util/misc/to_fixed.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

import '../../support/matchers.dart';
import '../../support/utils.dart';

const double CHAR_WIDTH = 20;

final Map<String, dynamic> REFERENCE_TEXT_OBJECT =
    createReferenceObject('Text', {
  'width': CHAR_WIDTH,
  'height': 45.2,
  'text': 'x',
  'fontSize': 40,
  'fontWeight': 'normal',
  'fontFamily': 'Times New Roman',
  'fontStyle': 'normal',
  'lineHeight': 1.16,
  'underline': false,
  'overline': false,
  'linethrough': false,
  'textAlign': 'left',
  'textBackgroundColor': '',
  'charSpacing': 0,
  'styles': [],
  'direction': 'ltr',
  'pathStartOffset': 0,
  'pathSide': 'left',
  'pathAlign': 'baseline',
  'textDecorationThickness': 66.667,
});

FabricText createTextObject() => FabricText('x');

/// vitest `toEqual` ignores `undefined` properties: drop the null `path`
/// and `textDecorationColor` keys that the TS export leaves `undefined`.
Map<String, dynamic> withoutUndefined(Map<String, dynamic> m) =>
    Map<String, dynamic>.of(m)
      ..removeWhere(
          (k, v) => v == null && (k == 'path' || k == 'textDecorationColor'));

/// TS: `text.parent = { isOnACache: () => true }` (mock group).
class _CachedParentMock extends Group {
  @override
  bool isOnACache() => true;
}

class _UnderlinedText extends IText {
  _UnderlinedText(super.text);

  @override
  String getSvgTextDecoration(Map<String, dynamic> style) => 'underline';
}

List<Map<String, dynamic>> _stylesArray(List<Map<String, dynamic>> styles) => [
      for (var i = 0; i < styles.length; i++)
        {'style': styles[i], 'start': i, 'end': i + 1},
    ];

const String _toSvgNumFractionDigits1 =
    '''<g transform="matrix(1 0 0 1 60.5 23.1)" style=""  >
		<text xml:space="preserve" font-family="Times New Roman" font-size="40" font-style="normal" font-weight="normal" style="stroke: none; stroke-width: 1; stroke-dasharray: none; stroke-linecap: butt; stroke-dashoffset: 0; stroke-linejoin: miter; stroke-miterlimit: 4; fill: rgb(0,0,0); fill-rule: nonzero; opacity: 1; text-decoration-thickness: 6.7%; white-space: pre;" ><tspan x="-60" y="12.6" style="fill: rgb(255,0,0); " >x</tspan><tspan x="-40" y="12.6" style="fill: rgb(0,0,255); " >x</tspan><tspan x="-20" y="12.6" style="fill: rgb(0,128,0); " >x</tspan><tspan x="0" y="12.6" style="fill: rgb(255,255,0); " >x</tspan><tspan x="20" y="12.6" style="fill: rgb(255,192,203); " >x</tspan><tspan x="40" y="12.6" >x</tspan></text>
</g>
''';

const String _toSvgNumFractionDigits2 =
    '''<g transform="matrix(1 0 0 1 60.5 23.1)" style=""  >
		<text xml:space="preserve" font-family="Times New Roman" font-size="40" font-style="normal" font-weight="normal" style="stroke: none; stroke-width: 1; stroke-dasharray: none; stroke-linecap: butt; stroke-dashoffset: 0; stroke-linejoin: miter; stroke-miterlimit: 4; fill: rgb(0,0,0); fill-rule: nonzero; opacity: 1; text-decoration-thickness: 6.667%; white-space: pre;" ><tspan x="-60" y="12.566" style="fill: rgb(255,0,0); " >x</tspan><tspan x="-40" y="12.566" style="fill: rgb(0,0,255); " >x</tspan><tspan x="-20" y="12.566" style="fill: rgb(0,128,0); " >x</tspan><tspan x="0" y="12.566" style="fill: rgb(255,255,0); " >x</tspan><tspan x="20" y="12.566" style="fill: rgb(255,192,203); " >x</tspan><tspan x="40" y="12.566" >x</tspan></text>
</g>
''';

String _toSvgWithPathSnapshot() {
  final tspans = StringBuffer();
  for (var i = 0; i < 53; i++) {
    tspans.write('<tspan x="${-530 + 20 * i}" y="12.5656" >x</tspan>');
  }
  return '''<g transform="matrix(2 0 0 2 1061 46.2)" style=""  >
		<text xml:space="preserve" font-family="Times New Roman" font-size="40" font-style="normal" font-weight="normal" style="stroke: none; stroke-width: 1; stroke-dasharray: none; stroke-linecap: butt; stroke-dashoffset: 0; stroke-linejoin: miter; stroke-miterlimit: 4; fill: rgb(0,0,0); fill-rule: nonzero; opacity: 1; text-decoration-thickness: 13.3334%; white-space: pre;" >$tspans</text>
</g>
<g transform="matrix(1 0 0 1 30 35)" style=""  >
<path style="stroke: rgb(255,0,0); stroke-width: 1; stroke-dasharray: none; stroke-linecap: butt; stroke-dashoffset: 0; stroke-linejoin: miter; stroke-miterlimit: 4; fill: none; fill-rule: nonzero; opacity: 1;"  transform="matrix(2 0 0 2 1061 46.2)" d="M 10 10 L 50 10 L 50 60" stroke-linecap="round" />
</g>
''';
}

void main() {
  group('FabricText', () {
    tearDown(() {
      config.restoreDefaults();
    });

    test('toObject', () async {
      expect(
          withoutUndefined(objectSnapshot(FabricText('text').toObject())),
          equals({
            'angle': 0,
            'backgroundColor': '',
            'charSpacing': 0,
            'direction': 'ltr',
            'fill': 'rgb(0,0,0)',
            'fillRule': 'nonzero',
            'flipX': false,
            'flipY': false,
            'fontFamily': 'Times New Roman',
            'fontSize': 40,
            'fontStyle': 'normal',
            'fontWeight': 'normal',
            'globalCompositeOperation': 'source-over',
            'height': 45.2,
            'left': 0,
            'lineHeight': 1.16,
            'linethrough': false,
            'opacity': 1,
            'originX': 'center',
            'originY': 'center',
            'overline': false,
            'paintFirst': 'fill',
            'pathAlign': 'baseline',
            'pathSide': 'left',
            'pathStartOffset': 0,
            'scaleX': 1,
            'scaleY': 1,
            'shadow': null,
            'skewX': 0,
            'skewY': 0,
            'stroke': null,
            'strokeDashArray': null,
            'strokeDashOffset': 0,
            'strokeLineCap': 'butt',
            'strokeLineJoin': 'miter',
            'strokeMiterLimit': 4,
            'strokeUniform': false,
            'strokeWidth': 1,
            'styles': [],
            'text': 'text',
            'textAlign': 'left',
            'textBackgroundColor': '',
            'textDecorationThickness': 66.667,
            'top': 0,
            'type': 'Text',
            'underline': false,
            'visible': true,
            'width': 59.98,
          }));
    });

    test('fromObject', () async {
      expect((await FabricText.fromObject({'text': 'text'})).toObject(),
          equals(FabricText('text').toObject()));
    });

    group('caching of decorated text with a shadow', () {
      Shadow shadow() => Shadow({'color': 'red', 'offsetX': 8, 'offsetY': 8});

      for (final decoration in ['underline', 'overline', 'linethrough']) {
        test('needs its own cache with $decoration and a shadow', () {
          final text = FabricText('Shadow', {
            'objectCaching': false,
            decoration: true,
            'shadow': shadow(),
          });
          expect(text.needsItsOwnCache(), isTrue);
          expect(text.shouldCache(), isTrue);
        });
      }

      test('needs its own cache with a character-level decoration and a shadow',
          () {
        final text = FabricText('Shadow', {
          'objectCaching': false,
          'styles': {
            0: {
              2: {'underline': true}
            }
          },
          'shadow': shadow(),
        });
        expect(text.needsItsOwnCache(), isTrue);
        expect(text.shouldCache(), isTrue);
      });

      test('needs its own cache inside a cached parent', () {
        final text = FabricText('Shadow', {
          'underline': true,
          'shadow': shadow(),
        });
        text.parent = _CachedParentMock();
        expect(text.shouldCache(), isTrue);
        text.underline = false;
        expect(text.shouldCache(), isFalse);
      });

      test('keeps the default caching without a shadow or without a decoration',
          () {
        final withoutShadow = FabricText('Shadow', {
          'objectCaching': false,
          'underline': true,
        });
        final withoutDecoration = FabricText('Shadow', {
          'objectCaching': false,
          'shadow': shadow(),
        });
        for (final text in [withoutShadow, withoutDecoration]) {
          expect(text.needsItsOwnCache(), isFalse);
          expect(text.shouldCache(), isFalse);
        }
      });
    });

    group('measuring, splitting', () {
      test('measuring', () {
        cache.clearFontCache();
        const zwc = '​';
        final text = FabricText('');
        final style = text.getCompleteStyleDeclaration(0, 0);
        final measurement = text.$measureChar('a', style, zwc, style);
        expect({
          'kernedWidth': jsRound(measurement.kernedWidth),
          'width': jsRound(measurement.width),
        }, equals({'kernedWidth': 18, 'width': 18}));
        final again = text.$measureChar('a', style, zwc, style);
        expect(measurement.width, again.width);
        expect(measurement.kernedWidth, again.kernedWidth);
      });

      test('refreshes the measuring context when the env document changes', () {
        cache.clearFontCache();
        final env = getEnv();
        final iframe = getFabricDocument().createElement('iframe')
            as web.HTMLIFrameElement;
        getFabricDocument().body!.appendChild(iframe);
        final nextWindow = iframe.contentWindow!;
        final nextDocument = nextWindow.document;
        final jsDoc = nextDocument as JSObject;
        final createElement = jsDoc['createElement'] as JSFunction;
        final calls = <String>[];
        // vi.spyOn(nextDocument, 'createElement')
        jsDoc['createElement'] = ((JSString tagName, [JSAny? options]) {
          calls.add(tagName.toDart);
          return createElement.callAsFunction(jsDoc, tagName, options);
        }).toJS;
        final text = FabricText('');
        final style = text.getCompleteStyleDeclaration(0, 0);

        try {
          text.$measureChar('a', style, null, {});
          cache.clearFontCache();
          setEnv(env.copyWith(document: nextDocument));
          text.$measureChar('b', style, null, {});

          expect(calls, contains('canvas'));
        } finally {
          setEnv(env);
          iframe.remove();
        }
      });

      test('splits into lines', () {
        final text = FabricText('test foo bar-baz\nqux');
        final info = text.$splitTextIntoLines(text.text);
        final line0 = 'test foo bar-baz'.split('');
        final line1 = 'qux'.split('');
        expect(
            {
              '_unwrappedLines': info.$unwrappedLines,
              'graphemeLines': info.graphemeLines,
              'graphemeText': info.graphemeText,
              'lines': info.lines,
            },
            equals({
              '_unwrappedLines': [line0, line1],
              'graphemeLines': [line0, line1],
              'graphemeText': 'test foo bar-baz\nqux'.split(''),
              'lines': ['test foo bar-baz', 'qux'],
            }));
      });
    });

    test('toSVG with NUM_FRACTION_DIGITS', () async {
      final text = await FabricText.fromObject({
        'left': 60.5,
        'top': 23.1,
        'text': 'xxxxxx',
        'styles': _stylesArray([
          {'fill': 'red'},
          {'fill': 'blue'},
          {'fill': 'green'},
          {'fill': 'yellow'},
          {'fill': 'pink'},
        ]),
      });
      config.configure({'NUM_FRACTION_DIGITS': 1});
      expect(text.toSVG(), equalsSVG(_toSvgNumFractionDigits1));
      config.configure({'NUM_FRACTION_DIGITS': 3});
      expect(text.toSVG(), equalsSVG(_toSvgNumFractionDigits2));
    });

    test('toSVG with a path', () async {
      final path = Path('M 10 10 H 50 V 60', {'fill': '', 'stroke': 'red'});
      final text = FabricText(
          'xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx',
          {'scaleX': 2, 'scaleY': 2, 'left': 1061, 'top': 46.2});
      final plainSvg = text.toSVG();
      text.path = path;
      final svg = text.toSVG();
      expect(text.toSVG(), equalsSVG(_toSvgWithPathSnapshot()));
      expect(svg.contains(plainSvg), isFalse);
    });

    test('subscript/superscript', () async {
      final text = await FabricText.fromObject({
        'text': 'xxxxxx',
        'styles': _stylesArray([
          {'stroke': 'black', 'fill': 'blue'},
          {'fill': 'blue'},
          {'fontSize': 4, 'deltaY': 20},
          {'stroke': 'black', 'fill': 'blue'},
          {'fill': 'blue'},
          {'fontSize': 4, 'deltaY': 20},
        ]),
      });
      text.setSuperscript(1, 2);
      text.setSuperscript(2, 3);
      text.setSubscript(3, 4);
      text.setSubscript(4, 5);
      expect(
          cloneDeepWith(text.toObject()['styles'],
              (v, k) => v is double ? toFixed(v, 10) : null),
          equals([
            {
              'end': 1,
              'start': 0,
              'style': {'fill': 'blue', 'stroke': 'black'},
            },
            {
              'end': 2,
              'start': 1,
              'style': {'deltaY': -14, 'fill': 'blue', 'fontSize': 24},
            },
            {
              'end': 3,
              'start': 2,
              'style': {'deltaY': 18.6, 'fontSize': 2.4},
            },
            {
              'end': 4,
              'start': 3,
              'style': {
                'deltaY': 4.4,
                'fill': 'blue',
                'fontSize': 24,
                'stroke': 'black',
              },
            },
            {
              'end': 5,
              'start': 4,
              'style': {'deltaY': 4.4, 'fill': 'blue', 'fontSize': 24},
            },
            {
              'end': 6,
              'start': 5,
              'style': {'deltaY': 20, 'fontSize': 4},
            },
          ]));
    });

    test('constructor', () {
      final text = createTextObject();
      expect(text, isNotNull, reason: 'Text instance should be created');
      expect(text, isA<FabricText>(),
          reason: 'should be instance of FabricText');
      expect(text, isA<FabricObject>(),
          reason: 'should be instance of FabricObject');
      expect(text.constructorType, 'Text', reason: 'type should be Text');
      expect(text.get('text'), 'x', reason: 'text should be "x"');
    });

    test('toString', () {
      final text = createTextObject();
      expect(text.toString(),
          '#<Text (1): { "text": "x", "fontFamily": "Times New Roman" }>',
          reason: 'toString should return expected string');
    });

    test('_getFontDeclaration', () {
      final text = createTextObject();
      var fontDecl = text.$getFontDeclaration();
      expect(fontDecl, isA<String>(), reason: 'it returns a string');
      expect(fontDecl, 'normal normal 40px "Times New Roman"',
          reason: 'default font declaration');

      text.fontFamily = '"Times New Roman"';
      fontDecl = text.$getFontDeclaration();
      expect(fontDecl, 'normal normal 40px "Times New Roman"',
          reason: 'font declaration with double quotes');

      text.fontFamily = "'Times New Roman'";
      fontDecl = text.$getFontDeclaration();
      expect(fontDecl, "normal normal 40px 'Times New Roman'",
          reason: 'font declaration with single quotes');

      fontDecl = text.$getFontDeclaration({'fontFamily': 'Arial'});
      expect(fontDecl, 'normal normal 40px "Arial"',
          reason: 'passed style should take precedence');
    });

    test('_getFontDeclaration with coma', () {
      final text = createTextObject();
      text.fontFamily = 'Arial, sans-serif';
      final fontDecl = text.$getFontDeclaration();
      expect(fontDecl, 'normal normal 40px Arial, sans-serif',
          reason: 'if multiple font name detected no quotes added');
    });

    for (final fontName in FabricText.genericFonts) {
      test('_getFontDeclaration with genericFont: $fontName', () {
        final text = createTextObject();
        text.fontFamily = fontName;
        var fontDecl = text.$getFontDeclaration();
        expect(fontDecl, 'normal normal 40px $fontName',
            reason: 'it does not quote genericFont');
        text.fontFamily = fontName.toUpperCase();
        fontDecl = text.$getFontDeclaration();
        expect(fontDecl, 'normal normal 40px ${fontName.toUpperCase()}',
            reason: 'it uses a non case sensitive logic');
      });
    }

    test('complexity', () {
      final text = createTextObject();
      expect(text.complexity(), 1, reason: 'complexity should be 1');
    });

    test('set', () {
      final text = createTextObject();
      expect(identical(text.set('text', 'bar'), text), isTrue,
          reason: 'should be chainable');
      text.set({'left': 1234, 'top': 2345, 'angle': 55});
      expect(text.get('left'), 1234, reason: 'left should be set');
      expect(text.get('top'), 2345, reason: 'top should be set');
      expect(text.get('angle'), 55, reason: 'angle should be set');
    });

    test('lineHeight with single line', () {
      final text = createTextObject();
      text.text = 'text with one line';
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
      final text = createTextObject();
      text.text = 'text with\ntwo lines';
      text.lineHeight = 0.1;
      text.initDimensions();
      final height = text.height;
      final minimumHeight = text.fontSize * text.$fontSizeMult;
      expect(height > minimumHeight, isTrue,
          reason: 'text height is always bigger than minimum Height');
    });

    test('set with "hash"', () {
      final text = createTextObject();
      text.set({'opacity': 0.123, 'fill': 'red', 'fontFamily': 'blah'});
      expect(text.opacity, 0.123, reason: 'opacity should be set');
      expect(text.fill, 'red', reason: 'fill should be set');
      expect(text.fontFamily, 'blah', reason: 'fontFamily should be set');
    });

    test('get bounding rect after init', () {
      const string =
          'Some long text, the quick brown fox jumps over the lazy dog etc... blah blah blah';
      final text = FabricText(string, {
        'left': 30,
        'top': 30,
        'fill': '#ffffff',
        'fontSize': 24,
        'fontWeight': 'normal',
        'fontFamily': 'Arial',
        'originY': 'bottom',
      });
      final br = text.getBoundingRect();
      text.setCoords();
      final br2 = text.getBoundingRect();
      expect([br.left, br.top, br.width, br.height],
          equals([br2.left, br2.top, br2.width, br2.height]),
          reason:
              'text bounding box is the same before and after calling setCoords');
    });

    test('Text.fromElement', () async {
      config.configure({'NUM_FRACTION_DIGITS': 2});
      final elText = getFabricDocument().createElement('text');
      elText.textContent = 'x';
      final text = await FabricText.fromElement(elText);
      expect(text, isA<FabricText>(),
          reason: 'should be instance of FabricText');
      final expectedObject = {
        ...REFERENCE_TEXT_OBJECT,
        'left': 0,
        'top': -14.05,
        'width': 8,
        'height': 18.08,
        'fontSize': 16,
        'originX': 'center',
      };
      expect(withoutUndefined(text.toObject()), equals(expectedObject),
          reason: 'parsed object is what expected');
    });

    test('fromElement with custom attributes', () async {
      config.configure({'NUM_FRACTION_DIGITS': 2});
      final elTextWithAttrs = createSVGElement('text', {
        'x': 10,
        'y': 20,
        'fill': 'rgb(255,255,255)',
        'opacity': 0.45,
        'stroke': 'blue',
        'stroke-width': 3,
        'stroke-dasharray': '5, 2',
        'stroke-linecap': 'round',
        'stroke-linejoin': 'bevel',
        'stroke-miterlimit': 5,
        'font-family': 'Monaco',
        'font-style': 'italic',
        'font-weight': 'bold',
        'font-size': 123,
        'letter-spacing': '1em',
        'text-decoration': 'underline',
        'text-decoration-color': 'green',
        'text-anchor': 'middle',
      });
      elTextWithAttrs.textContent = 'x';
      final textWithAttrs = await FabricText.fromElement(elTextWithAttrs);
      // temp workaround for text objects not obtaining width under node
      textWithAttrs.width = CHAR_WIDTH;
      expect(textWithAttrs, isA<FabricText>(),
          reason: 'should be instance of FabricText');
      final expectedObject = {
        ...REFERENCE_TEXT_OBJECT,
        /* left varies slightly due to node-canvas rendering */
        'left': toFixed('${textWithAttrs.left}', 2),
        'top': -88.03,
        'width': CHAR_WIDTH,
        'height': 138.99,
        'fill': 'rgb(255,255,255)',
        'opacity': 0.45,
        'stroke': 'blue',
        'strokeWidth': 3,
        'strokeDashArray': [5, 2],
        'strokeLineCap': 'round',
        'strokeLineJoin': 'bevel',
        'strokeMiterLimit': 5,
        'fontFamily': 'Monaco',
        'paintFirst': 'fill',
        'fontStyle': 'italic',
        'charSpacing': 1000,
        'fontWeight': 'bold',
        'fontSize': 123,
        'underline': true,
        'textDecorationColor': 'green',
      };
      expect(withoutUndefined(textWithAttrs.toObject()), equals(expectedObject),
          reason: 'textWithAttrs should match expected object');
    });

    test('dimensions after text change', () {
      final text = FabricText('x');
      expect(text.width, CHAR_WIDTH,
          reason: 'initial width should be CHAR_WIDTH');
      text.set('text', 'xx');
      expect(text.width, CHAR_WIDTH * 2,
          reason: 'width after change should be 2 * CHAR_WIDTH');
    });

    test('dimensions without text', () {
      final text = FabricText('');
      expect(text.width, 2, reason: 'width should be 2');
    });

    test('setting fontFamily', () {
      final text = FabricText('x');
      text.set('fontFamily', 'foobar');
      expect(text.get('fontFamily'), 'foobar',
          reason: 'fontFamily should be foobar');
      text.set('fontFamily', '"Arial Black", Arial');
      expect(text.get('fontFamily'), '"Arial Black", Arial',
          reason: 'fontFamily with quotes should be preserved');
    });

    test('text styleHas', () {
      final text = FabricText('xxxxxx\nx y');
      text.styles = {};
      expect(text.styleHas('stroke'), isFalse,
          reason: 'the text style has no stroke');
      text.styles = {
        1: {
          0: {'stroke': 'red'}
        }
      };
      expect(text.styleHas('stroke'), isTrue,
          reason: 'the text style has stroke');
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
      expect(text.styles[1], isNull,
          reason:
              'the style has been cleaned since stroke was equal to text property');

      text.styles = {
        1: {
          0: {'stroke': 'blue'}
        }
      };
      text.stroke = 'red';
      text.cleanStyle('stroke');
      expect(text.styles[1]![0]!['stroke'], 'blue',
          reason: 'nothing to clean, style untouched');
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
      expect(text.stroke, 'red', reason: 'the stroke stays red');
      expect(text.styles[1]![0]!['fill'], 'red',
          reason:
              "the style has not been changed since it's a different property");
      expect(text.styles[1]![0]!['stroke'], isNull,
          reason:
              'the style has been cleaned since stroke was equal to text property');
      expect(text.styles[1]![1], isNull, reason: 'the style remains undefined');
      expect(text.styles[1]![2]!['stroke'], 'blue',
          reason: 'the style remains unchanged');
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
      expect(text.stroke, 'red', reason: 'the stroke stays red');
      expect(text.styles[1], isNull,
          reason:
              'the style has been cleaned since stroke was equal to text property');
    });

    test('text cleanStyle with empty styles', () {
      final text = FabricText('xxxxxx\nx y');
      text.styles = {
        1: {0: {}, 1: {}},
        2: {},
        3: {4: {}},
      };
      text.cleanStyle('any');
      expect(text.styles[1], isNull,
          reason:
              'the style has been cleaned since there was no useful information');
      expect(text.styles[2], isNull,
          reason:
              'the style has been cleaned since there was no useful information');
      expect(text.styles[3], isNull,
          reason:
              'the style has been cleaned since there was no useful information');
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
      expect(text.fill, 'blue', reason: 'the fill has been changed to blue');
      expect(text.styles[0], isNull, reason: 'all the style has been removed');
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
      expect(text.fill, 'black', reason: 'the fill remains black');
      expect(text.styles[0]![0]!['other'], 'value1',
          reason: 'style remains the same');
      expect(text.styles[0]![0]!.containsKey('full'), isFalse,
          reason: 'style remains undefined');
      expect(text.styles[0]![1]!['other'], 'value2',
          reason: 'style remains the same');
      expect(text.styles[0]![1]!.containsKey('full'), isFalse,
          reason: 'style remains undefined');
      expect(text.styles[0]![2]!['other'], 'value3',
          reason: 'style remains the same');
      expect(text.styles[0]![2]!.containsKey('full'), isFalse,
          reason: 'style remains undefined');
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
      expect(text.fill, 'red', reason: 'the fill has not been changed');
      expect(text.styles[0]![0]!['stroke'], 'black',
          reason: 'the non fill part of the style is still there');
      expect(text.styles[0]![0]!['fill'], isNull,
          reason: 'the fill part of the style has been removed');

      text.styles = {
        0: {
          0: {'fill': 'blue'},
          1: {'fill': 'blue'},
          2: {'fill': 'blue'},
        },
      };
      text.removeStyle('fill');
      expect(text.styles[0], isNull,
          reason: 'the styles got empty and has been removed');
    });

    test('text toObject removes empty style object', () {
      final text = FabricText('xxx');
      text.styles = {
        0: {0: {}}
      };
      final obj = text.toObject();
      expect(obj['styles'], equals([]),
          reason: 'empty style object has been removed');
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
      final obj = text.toObject();
      expect(
          obj['styles'],
          equals([
            {
              'start': 0,
              'end': 1,
              'style': {'textBackgroundColor': 'blue'},
            }
          ]),
          reason:
              'styles with only a textBackgroundColor property do not throw an error');
    });

    test('getFontCache works with fontWeight numbers', () {
      final text = FabricText('xxx', {'fontWeight': 400});
      text.initDimensions();
      final charCache = cache.charWidthsCache[text.fontFamily.toLowerCase()];
      final cacheProp = '${text.fontStyle}_400';
      expect(charCache != null && charCache.containsKey(cacheProp), isTrue,
          reason: '400 is converted to string');
    });

    test('getFontCache is case insensitive', () {
      final text =
          FabricText('xxx', {'fontWeight': 'BOld', 'fontStyle': 'NormaL'});
      final text2 =
          FabricText('xxx', {'fontWeight': 'bOLd', 'fontStyle': 'nORMAl'});
      text.initDimensions();
      text2.initDimensions();
      // TS passes the text object (destructured `{fontFamily, fontStyle,
      // fontWeight}`); the Dart API takes the equivalent map.
      Map<String, dynamic> props(FabricText t) => {
            'fontFamily': t.fontFamily,
            'fontStyle': t.fontStyle,
            'fontWeight': t.fontWeight,
          };
      final fontCache = cache.getFontCache(props(text));
      final cache2 = cache.getFontCache(props(text2));
      expect(identical(fontCache, cache2), isTrue,
          reason: 'you get the same cache');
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
      expect(iText.getSelectionStyles(0), equals([]),
          reason: 'should return empty array with no selection');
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
          ]),
          reason: 'should return correct styles');
      expect(iText.getSelectionStyles(2, 2), equals([]),
          reason: 'should return empty array when no styles defined');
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
      expect(iText.styles[0]![0], equals({'fill': '#112233'}),
          reason: 'styles should not be changed without selection');
      iText.setSelectionStyles({'fill': 'red', 'stroke': 'yellow'}, 0, 1);
      expect(iText.styles[0]![0], equals({'fill': 'red', 'stroke': 'yellow'}),
          reason: 'styles should be changed with selection');
      iText.setSelectionStyles({'fill': '#998877', 'stroke': 'yellow'}, 2, 3);
      expect(
          iText.styles[0]![2], equals({'fill': '#998877', 'stroke': 'yellow'}),
          reason: 'styles should be changed with another selection');
    });

    test('getStyleAtPosition', () {
      final iText =
          FabricText('test foo bar-baz\nqux', {'styles': sampleStyles()});
      expect(
          iText.getStyleAtPosition(2), equals({'textDecoration': 'overline'}),
          reason: 'should return style at position 2');
      expect(iText.getStyleAtPosition(1), equals({}),
          reason: 'should return empty object at position 1');
      expect(iText.getStyleAtPosition(18), equals({'fill': 'green'}),
          reason: 'should return style at position 18');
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
            // PORT NOTE: TS expects `textDecorationColor: undefined` with
            // `toEqual` (undefined props are ignored): the key is absent at
            // runtime (`pick` uses `key in this`, see the e2e snapshot
            // text/drag_and_drop/snapshots/drag-image-fabric.json).
          };
      expect(iText.getStyleAtPosition(0, true), equals(expected(true, false)),
          reason: 'styles do match at 0');
      expect(iText.getStyleAtPosition(2, true), equals(expected(false, true)),
          reason: 'styles do match at 2');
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
          "stroke-width: 30; font-family: 'Verdana'; font-size: 25px; fill: rgb(255,0,0); ",
          reason: 'style is as expected');
    });

    test('getSvgSpanStyles includes textDecorationColor', () {
      final iText = IText('test foo bar-baz',
          {'underline': true, 'textDecorationColor': 'blue'});
      final styleString =
          iText.getSvgSpanStyles({'fill': 'red', 'underline': true});
      expect(styleString, contains('text-decoration-color: blue;'));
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
          "stroke-width: 30; font-family: 'Verdana'; font-size: 25px; fill: rgb(255,0,0); white-space: pre; ",
          reason: 'style is as expected');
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

    test('getSvgTextDecoration with overline true produces correct output', () {
      final iText = IText('test foo bar-baz');
      final styleString = iText.getSvgTextDecoration({'overline': true});
      expect(styleString, 'overline', reason: 'style is as expected');
    });

    test(
        'getSvgTextDecoration with overline underline true produces correct output',
        () {
      final iText = IText('test foo bar-baz');
      final styleString =
          iText.getSvgTextDecoration({'overline': true, 'underline': true});
      expect(styleString, 'overline underline',
          reason: 'style is as expected with overline underline');
    });

    test(
        'getSvgTextDecoration with overline underline linethrough true produces correct output',
        () {
      final iText = IText('test foo bar-baz');
      final styleString = iText.getSvgTextDecoration(
          {'overline': true, 'underline': true, 'linethrough': true});
      expect(styleString, 'overline underline line-through',
          reason: 'style is as expected with all decorations');
    });

    test('getHeightOfLine measures height of a line', () {
      final text = FabricText('xxx\n');
      final height1 = text.getHeightOfLine(0);
      final height2 = text.getHeightOfLine(1);
      expect(jsRound(height1), 52, reason: 'height of line with text');
      expect(jsRound(height2), 52, reason: 'height of empty line');
      expect(height1, height2, reason: 'both lines should have same height');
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
          0,
          reason: 'zwc is a 0 width char');
      expect(box.kernedWidth, box2.kernedWidth,
          reason: 'measurements should be consistent');
    });

    Map<int, Map<int, Map<String, dynamic>>> manyFontSize4Styles() => {
          0: {
            for (var i = 0; i <= 16; i++) i: {'fontSize': 4}
          },
        };

    test('_deleteStyleDeclaration', () {
      final text = FabricText('aaa aaq ggg gg oee eee', {
        'styles': manyFontSize4Styles(),
        'width': 5,
      });
      text.$deleteStyleDeclaration(0, 10);
      expect(text.styles[0]![10], isNull, reason: 'style has been removed');
    });

    test('_setStyleDeclaration', () {
      final text = FabricText('aaa aaq ggg gg oee eee', {
        'styles': manyFontSize4Styles(),
        'width': 5,
      });
      final newStyle = <String, dynamic>{'fontSize': 10};
      text.$setStyleDeclaration(0, 10, newStyle);
      expect(identical(text.styles[0]![10], newStyle), isTrue,
          reason: 'style has been changed');
    });

    test('styleHas', () {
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
      expect(textbox.styleHas('fontSize'), isTrue,
          reason: 'style has fontSize');
      expect(textbox.styleHas('fontSize', 0), isTrue,
          reason: 'style has fontSize on line 0');
      expect(textbox.styleHas('fontSize', 1), isFalse,
          reason: 'style does not have fontSize on line 1');
      expect(textbox.styleHas('fontFamily'), isTrue,
          reason: 'style has fontFamily');
      expect(textbox.styleHas('fontFamily', 0), isFalse,
          reason: 'style does not have fontFamily on line 0');
      expect(textbox.styleHas('fontFamily', 1), isTrue,
          reason: 'style has fontFamily on line 1');
    });

    test('text with a path', () {
      final text = FabricText('a', {'path': Path('M0 0 h 100 v 100 h -100 z')});
      expect(text.path, isNotNull, reason: 'text has a path');
      expect(text.path!.segmentsInfo, isNotNull,
          reason: 'text has segmentsInfo calculated');
      expect(text.width, 100, reason: 'text width equals path width');
      expect(text.height, 100, reason: 'text height equals path height');
    });

    test('text with a path toObject', () {
      final text = FabricText('a', {'path': Path('M0 0 h 100 v 100 h -100 z')});
      final toObject = text.toObject();
      expect(toObject['path'], isNotNull, reason: 'export has a path');
    });

    test('text with a path fromObject', () async {
      final text = FabricText('a', {'path': Path('M0 0 h 100 v 100 h -100 z')});
      final toObject = text.toObject();
      final text2 = await FabricText.fromObject(toObject);
      expect(text2.path!.constructorType, 'Path',
          reason: 'the path is restored');
      expect(text2.path, isA<Path>(), reason: 'the path is a path');
      expect(toObject['path'], isNotNull,
          reason: 'the input has still a path property');
    });

    test('cacheProperties for text', () {
      expect(FabricText.cacheProperties.join('-'),
          'fill-stroke-strokeWidth-strokeDashArray-width-height-paintFirst-strokeUniform-strokeLineCap-strokeDashOffset-strokeLineJoin-strokeMiterLimit-backgroundColor-clipPath-fontSize-fontWeight-fontFamily-fontStyle-lineHeight-text-charSpacing-textAlign-styles-path-pathStartOffset-pathSide-pathAlign-underline-overline-linethrough-textBackgroundColor-direction-textDecorationThickness-textDecorationColor',
          reason: 'cache properties include text-specific ones');
    });

    test('_getLineLeftOffset', () {
      final text = FabricText('long line of text\nshort');
      expect(text.$getLineLeftOffset(1), 0, reason: 'with align left is 0');
      text.textAlign = 'right';
      expect(jsRound(text.$getLineLeftOffset(1)), 174,
          reason: 'with align right is diff between width and lineWidth');
      text.textAlign = 'center';
      expect(jsRound(text.$getLineLeftOffset(1)), 87,
          reason: 'with align center is split in 2');
      text.textAlign = 'justify';
      expect(text.$getLineLeftOffset(1), 0, reason: 'with align justify is 0');
      text.textAlign = 'justify-center';
      expect(text.$getLineLeftOffset(0), 0,
          reason: 'is zero for any line but not the last center');
      expect(jsRound(text.$getLineLeftOffset(1)), 87,
          reason: 'like align center');
      text.textAlign = 'justify-left';
      expect(text.$getLineLeftOffset(0), 0,
          reason: 'is zero for any line but not the last left');
      expect(text.$getLineLeftOffset(1), 0, reason: 'like align left');
      text.textAlign = 'justify-right';
      expect(text.$getLineLeftOffset(0), 0,
          reason: 'is zero for any line but not the last right');
      expect(jsRound(text.$getLineLeftOffset(1)), 174,
          reason: 'like align right');
    });

    test('_getLineLeftOffset with direction rtl', () {
      final text = FabricText('long line of text\nshort');
      text.direction = 'rtl';
      expect(jsRound(text.$getLineLeftOffset(1)), -174,
          reason:
              'with align left is diff between width and lineWidth, negative');
      text.textAlign = 'right';
      expect(text.$getLineLeftOffset(1), 0, reason: 'with align right is 0');
      text.textAlign = 'center';
      expect(jsRound(text.$getLineLeftOffset(1)), -87,
          reason: 'with align center is split in 2');
      text.textAlign = 'justify';
      expect(text.$getLineLeftOffset(1), 0, reason: 'with align justify is 0');
      text.textAlign = 'justify-center';
      expect(text.$getLineLeftOffset(0), 0,
          reason: 'is zero for any line but not the last center');
      expect(jsRound(text.$getLineLeftOffset(1)), -87,
          reason: 'like align center');
      text.textAlign = 'justify-left';
      expect(text.$getLineLeftOffset(0), 0,
          reason: 'is zero for any line but not the last left');
      expect(jsRound(text.$getLineLeftOffset(1)), -174,
          reason: 'like align left with rtl');
      text.textAlign = 'justify-right';
      expect(text.$getLineLeftOffset(0), 0,
          reason: 'is zero for any line but not the last right');
      expect(text.$getLineLeftOffset(1), 0,
          reason: 'like align right with rtl');
    });

    group('measuring, splitting', () {
      test('measuring a single char', () {
        cache.clearFontCache();
        final text = FabricText('');
        final style = text.getCompleteStyleDeclaration(0, 0);
        final measurement1 = text.$measureChar('a', style, '', style);
        final measurement2 = text.$measureChar('a', style, '', style);
        expect(measurement1.width, measurement2.width);
        expect(measurement1.kernedWidth, measurement2.kernedWidth);
        final cacheKeys = cache
            .charWidthsCache[text.fontFamily.toLowerCase()]?['normal_normal']
            ?.keys
            .iterator;
        expect(cacheKeys!.moveNext(), isTrue);
        expect(cacheKeys.current, isNot('undefineda'));
        expect(cacheKeys.moveNext(), isFalse);
      });
    });
  });

  // PORT extras: cases written during the port phase that have no exact
  // TS counterpart; kept for coverage.
  group('PORT extras', () {
    test('get2DCursorLocation', () {
      final text = FabricText('test foo bar-baz\nqux');
      expect(text.get2DCursorLocation(0),
          CursorLocation(lineIndex: 0, charIndex: 0));
      expect(text.get2DCursorLocation(17),
          CursorLocation(lineIndex: 1, charIndex: 0));
      expect(text.get2DCursorLocation(100),
          CursorLocation(lineIndex: 1, charIndex: 3));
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
}
