// Port of fabric.js `src/shapes/Text/TextSVGExportMixin.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/config.dart';
import 'package:fabric_dart/src/shapes/rect.dart';
import 'package:fabric_dart/src/shapes/text/text.dart';
import 'package:test/test.dart';

import '../../support/matchers.dart';

const String _textStyle =
    'stroke: none; stroke-width: 1; stroke-dasharray: none; stroke-linecap: butt; stroke-dashoffset: 0; stroke-linejoin: miter; stroke-miterlimit: 4; fill: rgb(0,0,0); fill-rule: nonzero; opacity: 1;';

String _wrap(
        String transform, String fontFamily, String thickness, String tspans) =>
    '''<g transform="matrix($transform)" style=""  >
		<text xml:space="preserve" font-family="$fontFamily" font-size="40" font-style="normal" font-weight="normal" style="$_textStyle text-decoration-thickness: $thickness%; white-space: pre;" >$tspans</text>
</g>
''';

final String _snapToSVG1 = _wrap('1 0 0 1 10.5 23.1', 'Times New Roman', '6.67',
    '<tspan x="-10" y="12.57" >x</tspan>');
final String _snapToSVG2 = _wrap('1 0 0 1 10.5 23.1', 'Arial', '6.67',
    '<tspan x="-10" y="12.57" >x</tspan>');
final String _snapJustified = _wrap(
    '1 0 0 1 60.5 49.32',
    'Times New Roman',
    '6.67',
    '<tspan x="-60" y="-13.65" >xxxxxx</tspan><tspan x="-60" y="38.78" style="white-space: pre; " >x </tspan><tspan x="40" y="38.78" >y</tspan>');
final String _snapDeltaY = _wrap('1 0 0 1 17 23', 'Times New Roman', '7',
    '<tspan x="-16" y="13" >x</tspan><tspan x="4" y="13"  dy="-14" style="font-size: 24px; " >x</tspan>');
final String _snapWithFont = _wrap(
    '1 0 0 1 60.5 49.32',
    'Times New Roman',
    '6.67',
    '<tspan x="-60" y="-13.65" style="font-family: \'Times New Roman\'; " >xxxxxx</tspan><tspan x="-60" y="38.78" style="white-space: pre; " >x </tspan><tspan x="40" y="38.78" >y</tspan>');
final String _snapWithFontAndOrigins = _wrap(
    '1 0 0 1 121 98.64',
    'Times New Roman',
    '6.67',
    '<tspan x="-60" y="-13.65" style="font-family: \'Times New Roman\'; " >xxxxxx</tspan><tspan x="-60" y="38.78" style="white-space: pre; " >x </tspan><tspan x="40" y="38.78" >y</tspan>');
final String _snapMultipleSpaces = _wrap(
    '1 0 0 1 105.5 23.1',
    'Times New Roman',
    '6.67',
    '<tspan x="-105" y="12.57" style="white-space: pre; " >x                 y</tspan>');
const String _snapClipPath =
    '''<g transform="matrix(1 0 0 1 100 50)" clip-path="url(#SVGID)"  >
<clipPath id="SVGID" >
			<text xml:space="preserve" font-family="Times New Roman" font-size="40" font-style="normal" font-weight="normal" style="$_textStyle text-decoration-thickness: 7%; white-space: pre;" ><tspan x="-122" y="13" >text as clipPath</tspan></text>
</clipPath>
<rect style="$_textStyle"  x="-100" y="-50" rx="0" ry="0" width="200" height="100" />
</g>
''';

Map<int, Map<int, Map<String, dynamic>>> _timesStyles() => {
      0: {
        for (var i = 0; i <= 5; i++) i: {'fontFamily': 'Times New Roman'}
      },
    };

void main() {
  group('TextSvgExport', () {
    test('exports text background color correctly', () {
      final myText =
          FabricText('text', {'backgroundColor': 'rgba(100, 0, 100)'});
      final svgString = myText.toSVG();
      expect(svgString.contains('fill="rgb(100,0,100)"'), isTrue);
      expect(svgString.contains('fill-opacity="1"'), isFalse);
    });

    test('exports text background color opacity correctly', () {
      final myText =
          FabricText('text', {'backgroundColor': 'rgba(100, 0, 100, 0.5)'});
      final svgString = myText.toSVG();
      expect(svgString.contains('fill-opacity="0.5"'), isTrue);
    });

    test('exports text svg styles correctly', () {
      final myText = FabricText('text', {'fill': 'rgba(100, 0, 100, 0.5)'});
      final svgStyles = myText.getSvgStyles();
      expect(svgStyles.contains('fill: rgb(100,0,100); fill-opacity: 0.5;'),
          isTrue);
      expect(svgStyles.contains('stroke="none"'), isFalse);
    });

    test('exports text decoration color in svg styles', () {
      final myText = FabricText(
          'text', {'underline': true, 'textDecorationColor': 'green'});
      final svgStyles = myText.getSvgStyles();
      expect(svgStyles.contains('text-decoration-color: green;'), isTrue);
    });

    test('deltay does not get exported in svgStyles', () {
      final myText =
          FabricText('text', {'fill': 'rgba(100, 0, 100, 0.5)', 'deltaY': -5});
      final svgStyles = myText.getSvgStyles();
      expect(svgStyles.contains('baseline-shift'), isFalse);
    });

    group('toSVG', () {
      setUp(() {
        config.configure({'NUM_FRACTION_DIGITS': 2});
      });

      tearDown(() {
        config.restoreDefaults();
      });

      test('toSVG', () {
        final text = FabricText('x', {'left': 10.5, 'top': 23.1});
        expect(text.toSVG(), equalsSVG(_snapToSVG1));
        text.set('fontFamily', 'Arial');
        expect(text.toSVG(), equalsSVG(_snapToSVG2));
      });

      test('toSVG justified', () {
        final text = FabricText('xxxxxx\nx y', {
          'textAlign': 'justify',
          'left': 60.5,
          'top': 49.32,
        });
        expect(text.toSVG(), equalsSVG(_snapJustified));
      });

      test('toSVG with multiple spaces', () {
        final text =
            FabricText('x                 y', {'left': 105.5, 'top': 23.1});
        expect(text.toSVG(), equalsSVG(_snapMultipleSpaces));
      });

      test('toSVG with deltaY', () {
        config.configure({'NUM_FRACTION_DIGITS': 0});
        final text = FabricText('xx', {
          'left': 17,
          'top': 23,
          'styles': {
            0: {
              1: {'deltaY': -14, 'fontSize': 24},
            },
          },
        });
        expect(text.toSVG(), equalsSVG(_snapDeltaY));
        config.configure({'NUM_FRACTION_DIGITS': 2});
      });

      test('toSVG with font', () {
        final text = FabricText('xxxxxx\nx y', {
          'textAlign': 'justify',
          'left': 60.5,
          'top': 49.32,
          'styles': _timesStyles(),
        });
        expect(text.toSVG(), equalsSVG(_snapWithFont));
      });

      test('toSVG with font and origins', () {
        final text = FabricText('xxxxxx\nx y', {
          'textAlign': 'justify',
          'originX': 'left',
          'originY': 'top',
          'left': 60.5,
          'top': 49.32,
          'styles': _timesStyles(),
        });
        expect(text.toSVG(), equalsSVG(_snapWithFontAndOrigins));
      });

      test('toSVG with text as a clipPath', () {
        config.configure({'NUM_FRACTION_DIGITS': 0});
        final clipPath = FabricText('text as clipPath');
        final rect =
            Rect({'width': 200, 'height': 100, 'left': 100, 'top': 50});
        rect.clipPath = clipPath;
        expect(rect.toSVG(), equalsSVG(_snapClipPath));
      });
    });
  });
}
