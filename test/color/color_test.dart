// Port of fabric.js `src/color/color.test.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/color/color.dart';
import 'package:fabric_dart/src/util/internals/js_compat.dart';
import 'package:test/test.dart';

/// JS `color.getSource().toString()`.
String src(Color c) => c.getSource().map(jsNumberToString).join(',');

void main() {
  group('Color regex and conversion tests', () {
    test('test color constructor', () {
      final color1 = Color();
      final color2 = Color(color1);
      final color3 = Color('ff5555');
      final color4 = Color('rgb(100,100,100)');
      final color5 = Color('rgba(100,100,100, 0.5)');
      final color6 = Color('hsl(262,80%,12%)');
      // empty args
      final color7 = Color();
      // toHexa rounds
      final color8 = Color([211.23213213, 0, 128.1233123131]);
      // transparent
      final color9 = Color('transparent');

      expect(src(color1), '0,0,0,1');
      expect(src(color2), '0,0,0,1');

      expect(color3.toHex(), 'FF5555');
      expect(color3, isA<Color>());

      expect(color4.toRgb(), 'rgb(100,100,100)');
      expect(color4, isA<Color>());

      expect(color5.toRgba(), 'rgba(100,100,100,0.5)');
      expect(color5, isA<Color>());

      expect(color6.toHsl(), 'hsl(262,80%,12%)');
      expect(color6, isA<Color>());

      expect(color7.toHex(), '000000');
      expect(color7, isA<Color>());

      expect(color8.toHexa(), 'D30080FF');

      expect(color9.getSource(), [255, 255, 255, 0]);
    });

    test('test getSource & setSource for color', () {
      final color = Color('ffffff');
      expect(color.getSource(), [255, 255, 255, 1]);

      color.setSource([0, 0, 0, 1]);
      expect(color.getSource(), [0, 0, 0, 1]);
    });

    test('test sourceFromRgb for color', () {
      expect(Color.sourceFromRgb('rgb(255,255,255)'), [255, 255, 255, 1]);
      expect(Color.sourceFromRgb('rgb(100,150,200)'), [100, 150, 200, 1]);
    });

    test('test static functions for Color class', () {
      expect(src(Color.fromRgb('rgb(255,0,0)')), '255,0,0,1');
      expect(src(Color.fromHsl('hsl(-20, 50.5%, 50%)')), '192,63,106,1');
      expect(src(Color.fromHex('FF0000')), '255,0,0,1');
    });

    test('Converts a hsl color to rgba', () {
      final color1 = Color('hsl(120, 100%, 50%)');
      expect(src(color1), '0,255,0,1');
    });

    test('Converts a hsl color with minuses and decimals to rgba', () {
      final color1 = Color('hsl(-20, 50.5%, 50%)');
      expect(src(color1), '192,63,106,1');
    });

    test('Converts a hsla color with minuses and decimals to rgba', () {
      final color1 = Color('hsla(-20, 50.5%, 50%, 0.4)');
      expect(src(color1), '192,63,106,0.4');
    });

    test(
        'Converts a hsla color with minuses and decimals and a % alpha to rgba',
        () {
      final color1 = Color('hsla(-20, 50.5%, 50%, 25%)');
      expect(src(color1), '192,63,106,0.25');
    });

    test('Converts a hsla color with angle deg to rgba', () {
      final color1 = Color('hsl(120deg,100%,50%)');
      expect(src(color1), '0,255,0,1');
    });

    test('Converts a hsla color with angle rad to rgba', () {
      final color1 = Color('hsl(2.0rad, 60%, 60%)');
      expect(src(color1), '103,214,92,1');
    });

    test('Converts a hsla color with angle turn to rgba', () {
      final color1 = Color('hsl(0.5turn , 100%, 50%)');
      expect(src(color1), '0,255,255,1');
    });

    test('Creates a color from rgba with decimals', () {
      final color1 = Color('rgba(120.1, 60.2, 30.3, 0.5)');
      expect(src(color1), '120.1,60.2,30.3,0.5');
    });

    test('Creates a color from rgb with decimals', () {
      final color1 = Color('rgb(120.1, 60.2, 30.3)');
      expect(src(color1), '120.1,60.2,30.3,1');
    });

    test('Create an unrecognised color', () {
      final color1 = Color('not a color');
      expect(color1.isUnrecognised, true);
      expect(src(color1), '0,0,0,1');
    });

    test('test toGrayscale for colors', () {
      final color1 = Color('red');
      final color2 = Color('ff5555');
      expect(src(color1), '255,0,0,1');
      color1.toGrayscale();
      expect(src(color1), '77,77,77,1');
      color2.toGrayscale();
      expect(color2.toHex(), '888888');
    });

    test('test setAlpha & getAlpha  for colors', () {
      final color1 = Color('red');
      expect(color1.getAlpha(), 1);
      color1.setAlpha(0.5);
      expect(color1.getAlpha(), 0.5);

      final color2 = Color('ffffffcc');
      expect(color2.getAlpha(), 0.8);
    });

    test('test overlayWith for colors', () {
      final color1 = Color('red');
      expect(src(color1), '255,0,0,1');
      expect(src(color1.overlayWith(color1)), '255,0,0,1');
      expect(src(color1.overlayWith('green')), '128,64,0,1');
    });

    test('test toBlackWhite for colors', () {
      final color1 = Color('red');
      final color2 = Color('333333');
      expect(src(color1), '255,0,0,1');
      color1.toBlackWhite(1);
      expect(src(color1), '255,255,255,1');
      color1.toBlackWhite();
      expect(src(color1), '255,255,255,1');
      color2.toBlackWhite();
      expect(color2.toHex(), '000000');
    });

    test('Create colors through keywords', () {
      final color1 = Color('red');
      final color2 = Color('RED');
      const red = 'rgb(255,0,0)';
      const rgbaRed = 'rgba(255,0,0,1)';
      const hslRed = 'hsl(0,100%,50%)';
      const hslaRed = 'hsla(0,100%,50%,1)';
      const hexRed = 'FF0000';
      const hexaRed = 'FF0000FF';

      expect(color1.toRgb(), red);
      expect(color2.toRgb(), red);
      expect(color2.toRgba(), rgbaRed);
      expect(color1.toRgba(), rgbaRed);
      expect(color2.toHsl(), hslRed);
      expect(color1.toHsl(), hslRed);
      expect(color2.toHsla(), hslaRed);
      expect(color1.toHsla(), hslaRed);
      expect(color2.toHex(), hexRed);
      expect(color1.toHex(), hexRed);
      expect(color2.toHexa(), hexaRed);
      expect(color1.toHexa(), hexaRed);
      expect(color2.getAlpha(), 1);
      expect(color1.getAlpha(), 1);
    });
  });

  group('test Color.fromHsla for color', () {
    final cases = <(String, String, List<num>)>[
      ('fromHsl', 'hsl(262,80%,12%)', [24, 6, 55, 1]),
      ('fromHsl (with whitespaces)', 'hsl( 262 , 80% , 12% )', [24, 6, 55, 1]),
      ('fromHsla', 'hsla(108,50%,50%,0.7)', [89, 191, 64, 0.7]),
      (
        'fromHsla (with whitespaces)',
        'hsla(  108  ,50%  , 50%    ,.2)',
        [89, 191, 64, 0.2]
      ),
      (
        'fromHsla no commas(with whitespaces)',
        'hsl( 108  50%   50%  / .5)',
        [89, 191, 64, 0.5]
      ),
      (
        'fromHsla with very counterClockwise value)',
        'hsl( -450,  50%,   50%, .5)',
        [127, 64, 191, 0.5]
      ),
      ('fromHsla with Saturation 0', 'hsla(0, 0%, 50%, 1)', [128, 128, 128, 1]),
    ];
    for (final (name, stringToParse, expectedSource) in cases) {
      test(name, () {
        final color = Color.fromHsla(stringToParse);
        expect(color, isA<Color>());
        expect(color.getSource(), expectedSource);

        final colorUppercase = Color.fromHsla(stringToParse.toUpperCase());
        expect(colorUppercase, isA<Color>());
        expect(colorUppercase.getSource(), expectedSource);
      });
    }
  });

  group('parsing colors for color', () {
    final cases = <(String, String, List<num>)>[
      ('fromRgb', 'rgb(255,255,255)', [255, 255, 255, 1]),
      ('fromRgb no commas', 'rgb(255 0 255)', [255, 0, 255, 1]),
      (
        'fromRgb (with whitespaces)',
        'rgb( 255 , 128 , 64 )',
        [255, 128, 64, 1]
      ),
      (
        'fromRgb no commas (with whitespaces)',
        'rgb( 255    128 64 )',
        [255, 128, 64, 1]
      ),
      ('fromRgb (percentage values)', 'rgb(100%,50%,25%)', [255, 127, 64, 1]),
      (
        'fromRgb (percentage values with whitespaces)',
        'rgb(100% ,   50% ,  25%)',
        [255, 127, 64, 1]
      ),
      ('fromRgba', 'rgba(255,12,10,0.5)', [255, 12, 10, 0.5]),
      ('fromRgba without commas', 'rgba(255 12 10 / 0.5)', [255, 12, 10, 0.5]),
      (
        'fromRgba (with spaces and missing 0)',
        'rgba( 255 , 12 , 10 , .3 )',
        [255, 12, 10, 0.3]
      ),
      (
        'fromRgba (with whitespaces)',
        'rgba( 255 , 33 , 44 , 0.6 )',
        [255, 33, 44, 0.6]
      ),
      (
        'fromRgba (percentage values)',
        'rgba(100%,50%,25%,33%)',
        [255, 127, 64, 0.33]
      ),
      (
        'fromRgba (percentage values)',
        'rgba(  100.00%  ,50.40%,   25.1%   ,  33%  )',
        [255, 129, 64, 0.33]
      ),
      (
        'fromRgba (percentage values with whitespaces)',
        'rgba(  100.00%  ,50.80%,   25.1%   ,  33%  )',
        [255, 130, 64, 0.33]
      ),
      (
        'fromRgba (percentage values with whitespaces no zeroes)',
        'rgba(  .99%  ,50.40%,   25.1%   ,  .33  )',
        [3, 129, 64, 0.33]
      ),
    ];
    for (final (name, stringToParse, expectedSource) in cases) {
      test(name, () {
        final color = Color.fromRgba(stringToParse);
        expect(color, isA<Color>());
        expect(color.getSource(), expectedSource);

        final colorUppercase = Color.fromRgb(stringToParse.toUpperCase());
        expect(colorUppercase, isA<Color>());
        expect(colorUppercase.getSource(), expectedSource);
      });
    }
  });
}
