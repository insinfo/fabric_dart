// Port of fabric.js `src/color/color.test.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/color/color.dart';
import 'package:test/test.dart';

String src(Color c) => c.getSource().map((v) {
      return v == v.truncateToDouble() ? v.toInt().toString() : v.toString();
    }).join(',');

void main() {
  group('Color regex and conversion tests', () {
    test('test color constructor', () {
      final color1 = Color();
      final color2 = Color(color1);
      final color3 = Color('ff5555');
      final color4 = Color('rgb(100,100,100)');
      final color5 = Color('rgba(100,100,100, 0.5)');
      final color6 = Color('hsl(262,80%,12%)');
      final color7 = Color();
      final color8 = Color([211.23213213, 0, 128.1233123131]);
      final color9 = Color('transparent');

      expect(src(color1), '0,0,0,1');
      expect(src(color2), '0,0,0,1');
      expect(color3.toHex(), 'FF5555');
      expect(color4.toRgb(), 'rgb(100,100,100)');
      expect(color5.toRgba(), 'rgba(100,100,100,0.5)');
      expect(color6.toHsl(), 'hsl(262,80%,12%)');
      expect(color7.toHex(), '000000');
      expect(color8.toHexa(), 'D30080FF');
      expect(color9.getSource(), [255, 255, 255, 0]);
    });

    test('getSource & setSource', () {
      final color = Color('ffffff');
      expect(color.getSource(), [255, 255, 255, 1]);
      color.setSource([0, 0, 0, 1]);
      expect(color.getSource(), [0, 0, 0, 1]);
    });

    test('sourceFromRgb', () {
      expect(Color.sourceFromRgb('rgb(255,255,255)'), [255, 255, 255, 1]);
      expect(Color.sourceFromRgb('rgb(100,150,200)'), [100, 150, 200, 1]);
    });

    test('static functions', () {
      expect(src(Color.fromRgb('rgb(255,0,0)')), '255,0,0,1');
      expect(src(Color.fromHsl('hsl(-20, 50.5%, 50%)')), '192,63,106,1');
      expect(src(Color.fromHex('FF0000')), '255,0,0,1');
    });

    test('hsl conversions', () {
      expect(src(Color('hsl(120, 100%, 50%)')), '0,255,0,1');
      expect(src(Color('hsl(-20, 50.5%, 50%)')), '192,63,106,1');
      expect(src(Color('hsla(-20, 50.5%, 50%, 0.4)')), '192,63,106,0.4');
      expect(src(Color('hsla(-20, 50.5%, 50%, 25%)')), '192,63,106,0.25');
      expect(src(Color('hsl(120deg,100%,50%)')), '0,255,0,1');
      expect(src(Color('hsl(2.0rad, 60%, 60%)')), '103,214,92,1');
      expect(src(Color('hsl(0.5turn , 100%, 50%)')), '0,255,255,1');
    });

    test('rgb with decimals', () {
      expect(src(Color('rgba(120.1, 60.2, 30.3, 0.5)')), '120.1,60.2,30.3,0.5');
      expect(src(Color('rgb(120.1, 60.2, 30.3)')), '120.1,60.2,30.3,1');
    });

    test('unrecognised color', () {
      final color1 = Color('not a color');
      expect(color1.isUnrecognised, isTrue);
      expect(src(color1), '0,0,0,1');
    });

    test('toGrayscale', () {
      final color1 = Color('red');
      final color2 = Color('ff5555');
      expect(src(color1), '255,0,0,1');
      color1.toGrayscale();
      expect(src(color1), '77,77,77,1');
      color2.toGrayscale();
      expect(color2.toHex(), '888888');
    });

    test('setAlpha & getAlpha', () {
      final color1 = Color('red');
      expect(color1.getAlpha(), 1);
      color1.setAlpha(0.5);
      expect(color1.getAlpha(), 0.5);
      expect(Color('ffffffcc').getAlpha(), 0.8);
    });

    test('overlayWith', () {
      final color1 = Color('red');
      expect(src(color1.overlayWith(color1)), '255,0,0,1');
      expect(src(color1.overlayWith('green')), '128,64,0,1');
    });

    test('toBlackWhite', () {
      final color1 = Color('red');
      final color2 = Color('333333');
      color1.toBlackWhite(1);
      expect(src(color1), '255,255,255,1');
      color1.toBlackWhite();
      expect(src(color1), '255,255,255,1');
      color2.toBlackWhite();
      expect(color2.toHex(), '000000');
    });

    test('keywords', () {
      final color1 = Color('red');
      final color2 = Color('RED');
      for (final c in [color1, color2]) {
        expect(c.toRgb(), 'rgb(255,0,0)');
        expect(c.toRgba(), 'rgba(255,0,0,1)');
        expect(c.toHsl(), 'hsl(0,100%,50%)');
        expect(c.toHsla(), 'hsla(0,100%,50%,1)');
        expect(c.toHex(), 'FF0000');
        expect(c.toHexa(), 'FF0000FF');
        expect(c.getAlpha(), 1);
      }
    });
  });

  group('Color.fromHsla', () {
    final cases = <String, List<num>>{
      'hsl(262,80%,12%)': [24, 6, 55, 1],
      'hsl( 262 , 80% , 12% )': [24, 6, 55, 1],
      'hsla(108,50%,50%,0.7)': [89, 191, 64, 0.7],
      'hsla(  108  ,50%  , 50%    ,.2)': [89, 191, 64, 0.2],
      'hsl( 108  50%   50%  / .5)': [89, 191, 64, 0.5],
      'hsl( -450,  50%,   50%, .5)': [127, 64, 191, 0.5],
      'hsla(0, 0%, 50%, 1)': [128, 128, 128, 1],
    };
    cases.forEach((str, expected) {
      test(str, () {
        expect(Color.fromHsla(str).getSource(), expected);
        expect(Color.fromHsla(str.toUpperCase()).getSource(), expected);
      });
    });
  });

  group('parsing rgb colors', () {
    final cases = <String, List<num>>{
      'rgb(255,255,255)': [255, 255, 255, 1],
      'rgb(255 0 255)': [255, 0, 255, 1],
      'rgb( 255 , 128 , 64 )': [255, 128, 64, 1],
      'rgb( 255    128 64 )': [255, 128, 64, 1],
      'rgb(100%,50%,25%)': [255, 127, 64, 1],
      'rgb(100% ,   50% ,  25%)': [255, 127, 64, 1],
      'rgba(255,12,10,0.5)': [255, 12, 10, 0.5],
      'rgba(255 12 10 / 0.5)': [255, 12, 10, 0.5],
      'rgba( 255 , 12 , 10 , .3 )': [255, 12, 10, 0.3],
      'rgba( 255 , 33 , 44 , 0.6 )': [255, 33, 44, 0.6],
      'rgba(100%,50%,25%,33%)': [255, 127, 64, 0.33],
      'rgba(  100.00%  ,50.40%,   25.1%   ,  33%  )': [255, 129, 64, 0.33],
      'rgba(  100.00%  ,50.80%,   25.1%   ,  33%  )': [255, 130, 64, 0.33],
      'rgba(  .99%  ,50.40%,   25.1%   ,  .33  )': [3, 129, 64, 0.33],
    };
    cases.forEach((str, expected) {
      test(str, () {
        expect(Color.fromRgba(str).getSource(), expected);
        expect(Color.fromRgb(str.toUpperCase()).getSource(), expected);
      });
    });
  });
}
