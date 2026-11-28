// Port of fabric.js small `util/misc/*.spec.ts`, `util/internals/*.spec.ts`,
// `util/lang_string.spec.ts`, `cache.spec.ts` (main cases).
@TestOn('browser')
library;

import 'dart:math' as math;

import 'package:fabric_dart/src/cache.dart';
import 'package:fabric_dart/src/config.dart';
import 'package:fabric_dart/src/env/index.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/typedefs.dart';
import 'package:fabric_dart/src/util/internals/clone_styles.dart';
import 'package:fabric_dart/src/util/internals/find_right.dart';
import 'package:fabric_dart/src/util/internals/get_random_int.dart';
import 'package:fabric_dart/src/util/internals/if_na_n.dart';
import 'package:fabric_dart/src/util/internals/js_compat.dart';
import 'package:fabric_dart/src/util/internals/remove_from_array.dart';
import 'package:fabric_dart/src/util/internals/svg_export_check.dart';
import 'package:fabric_dart/src/util/lang_string.dart';
import 'package:fabric_dart/src/util/misc/bounding_box_from_points.dart';
import 'package:fabric_dart/src/util/misc/cap_value.dart';
import 'package:fabric_dart/src/util/misc/cos.dart';
import 'package:fabric_dart/src/util/misc/dom.dart';
import 'package:fabric_dart/src/util/misc/find_scale_to.dart';
import 'package:fabric_dart/src/util/misc/pick.dart';
import 'package:fabric_dart/src/util/misc/project_stroke/index.dart';
import 'package:fabric_dart/src/util/misc/radians_degrees_conversion.dart';
import 'package:fabric_dart/src/util/misc/resolve_origin.dart';
import 'package:fabric_dart/src/util/misc/sin.dart';
import 'package:fabric_dart/src/util/misc/svg_export.dart';
import 'package:fabric_dart/src/util/misc/svg_parsing.dart';
import 'package:fabric_dart/src/util/misc/text_styles.dart';
import 'package:fabric_dart/src/util/misc/to_fixed.dart';
import 'package:test/test.dart';

void main() {
  group('js_compat', () {
    test('number formatting and parsing', () {
      expect(jsNumToString(10.0), '10');
      expect(jsNumToString(-0.0), '0');
      expect(jsNumToString(0.5), '0.5');
      expect(parseFloat('10px'), 10);
      expect(parseFloat('abc').isNaN, isTrue);
      expect(jsParseInt('ff', 16), 255);
      expect(jsParseInt('12.7'), 12);
      expect(jsRound(2.5), 3);
      expect(jsRound(-2.5), -2);
      expect(jsToFixed(1.005, 2), '1.00');
      expect(jsMod(-1, 360), -1);
    });
  });

  group('toFixed', () {
    test('rounds', () {
      expect(toFixed('166.66666666666666666666', 2), 166.67);
      expect(toFixed(166.66666666666666666666, 5), 166.66667);
      expect(toFixed(166.66666666666666666666, 0), 167);
      expect(toFixed(166, 2), 166);
    });
  });

  group('cos / sin / radians', () {
    test('known values', () {
      expect(cos(0), 1);
      expect(cos(math.pi / 2), 0);
      expect(cos(math.pi), -1);
      expect(cos(3 * math.pi / 2), 0);
      expect(sin(0), 0);
      expect(sin(math.pi / 2), 1);
      expect(sin(math.pi), 0);
      expect(sin(3 * math.pi / 2), -1);
      expect(sin(-math.pi / 2), -1);
      expect(degreesToRadians(180), math.pi);
      expect(radiansToDegrees(math.pi), 180);
    });
  });

  group('capValue / findScaleTo / boundingBox / resolveOrigin', () {
    test('capValue', () {
      expect(capValue(3, 10, 70), 10);
      expect(capValue(3, 1, 70), 3);
      expect(capValue(3, 80, 70), 70);
    });
    test('findScaleTo', () {
      final source = TSize(width: 200, height: 100);
      final destination = TSize(width: 100, height: 50);
      expect(findScaleToFit(source, destination), 0.5);
      expect(findScaleToCover(source, TSize(width: 100, height: 100)), 1);
    });
    test('makeBoundingBoxFromPoints', () {
      final bbox = makeBoundingBoxFromPoints(
          [Point(50, 50), Point(-50, 50), Point(50, -50), Point(-50, -50)]);
      expect(bbox.left, -50);
      expect(bbox.top, -50);
      expect(bbox.width, 100);
      expect(bbox.height, 100);
    });
    test('resolveOrigin', () {
      expect(resolveOrigin('left'), -0.5);
      expect(resolveOrigin('center'), 0);
      expect(resolveOrigin('bottom'), 0.5);
      expect(resolveOrigin(0.75), 0.25);
    });
  });

  group('svgParsing', () {
    test('getSvgAttributes', () {
      expect(getSvgAttributes(''),
          ['instantiated_by_use', 'style', 'id', 'class']);
      expect(getSvgAttributes('stop'), [
        'instantiated_by_use',
        'style',
        'id',
        'class',
        'offset',
        'stop-color',
        'stop-opacity',
      ]);
    });
    test('parseUnit', () {
      expect(parseUnit('30mm').round(), 113);
      expect(parseUnit('30cm').round(), 1134);
      expect(parseUnit('30in').round(), 2880);
      expect(parseUnit('30pt').round(), 40);
      expect(parseUnit('30pc').round(), 480);
      expect(parseUnit('30em', 10), 300);
      expect(parseUnit('30'), 30);
    });
    test('parsePreserveAspectRatioAttribute', () {
      var parsed = parsePreserveAspectRatioAttribute('none');
      expect(parsed.meetOrSlice, 'meet');
      expect(parsed.alignX, 'none');
      expect(parsed.alignY, 'none');
      parsed = parsePreserveAspectRatioAttribute('none slice');
      expect(parsed.meetOrSlice, 'slice');
      parsed = parsePreserveAspectRatioAttribute('XmidYmax meet');
      expect(parsed.alignX, 'mid');
      expect(parsed.alignY, 'max');
      parsed = parsePreserveAspectRatioAttribute('XmidYmin');
      expect(parsed.meetOrSlice, 'meet');
      expect(parsed.alignY, 'min');
    });
    test('colorPropToSVG / createSVGRect / matrixToSVG', () {
      expect(colorPropToSVG('fill', 'rgba(255,0,0,0.5)'),
          'fill: rgb(255,0,0); fill-opacity: 0.5; ');
      expect(colorPropToSVG('fill', null), 'fill: none; ');
      expect(colorPropToSVG('stroke', 'red', false), 'stroke="rgb(255,0,0)" ');
      expect(
          createSVGRect(
              'red', TBBox(left: 1, top: 2, width: 3, height: 4.123456)),
          '<rect fill="rgb(255,0,0)"  x="1" y="2" width="3" height="4.1235"></rect>');
      expect(
          matrixToSVG([1, 0, 0, 1, 10.123456, 0]), 'matrix(1 0 0 1 10.1235 0)');
    });
  });

  group('internals', () {
    test('removeFromArray', () {
      var testArray = <Object>[1, 2, 3, 4, 5];
      removeFromArray(testArray, 2);
      expect(testArray, [1, 3, 4, 5]);
      expect(identical(removeFromArray(testArray, 1), testArray), isTrue);
      testArray = [1, 2, 3, 1];
      removeFromArray(testArray, 1);
      expect(testArray, [2, 3, 1]);
      testArray = ['0'];
      removeFromArray(testArray, 0);
      expect(testArray, ['0']);
    });
    test('getRandomInt', () {
      final original = mathRandom;
      mathRandom = () => 0.1;
      expect(getRandomInt(0, 10), 1);
      mathRandom = () => 0;
      expect(getRandomInt(4, 9), 4);
      mathRandom = () => 0.999999999999999;
      expect(getRandomInt(4, 9), 9);
      mathRandom = original;
      for (var i = 0; i < 100; i++) {
        final r = getRandomInt(100, 200);
        expect(r, inInclusiveRange(100, 200));
      }
    });
    test('findIndexRight / ifNaN', () {
      expect(findIndexRight<int>([1, 2, 3, 2], (v, _, __) => v == 2), 3);
      expect(findIndexRight<int>([1], (v, _, __) => v == 2), -1);
      expect(ifNaN(double.nan, 5), 5);
      expect(ifNaN(3, 5), 3);
    });
    test('cloneStyles', () {
      final style = <String, dynamic>{'fill': 'blue', 'fontSize': 44};
      final testObject = {
        0: {0: style, 6: style},
        2: {3: style},
      };
      final cloned = cloneStyles(testObject);
      expect(cloned, testObject);
      expect(identical(cloned[2]![3], testObject[2]![3]), isFalse);
    });
    test('svgExportCheck', () {
      expect(isSafeSvgStyleValue('red'), isTrue);
      expect(isSafeSvgStyleValue('url(javascript:x)'), isFalse);
      expect(isSafeSvgStyleValue('a;b'), isFalse);
      expect(getSafeSvgStyleNumber('12'), '12');
      expect(getSafeSvgStyleNumber('abc', 'x'), 'x');
    });
  });

  group('lang_string', () {
    test('graphemeSplit', () {
      expect(graphemeSplit('foo'), ['f', 'o', 'o']);
      expect(graphemeSplit('f🙂o'), ['f', '🙂', 'o']);
      expect(graphemeSplit('f🇱🇹🇱🇹o'), ['f', '🇱🇹', '🇱🇹', 'o']);
    });
    test('escapeXml', () {
      expect(escapeXml('foo bar'), 'foo bar');
      expect(escapeXml('foo <span>bar</span>'),
          'foo &lt;span&gt;bar&lt;/span&gt;');
      expect(escapeXml('<"\'&>'), '&lt;&quot;&apos;&amp;&gt;');
      expect(escapeXml('1\n2'), '1\n2');
      expect(escapeXml(10.0), '10');
    });
    test('capitalize', () {
      expect(capitalize('foo'), 'Foo');
      expect(capitalize(''), '');
      expect(capitalize('Foo'), 'Foo');
      expect(capitalize('foo-bar-baz'), 'Foo-bar-baz');
      expect(capitalize('FOO'), 'Foo');
      expect(capitalize('FoobaR'), 'Foobar');
      expect(capitalize('FoobaR', true), 'FoobaR');
      expect(capitalize('2foo'), '2foo');
    });
  });

  group('textStyles', () {
    test('stylesToArray / stylesFromArray roundtrip', () {
      const text = 'abc\ndef';
      final styles = {
        0: {
          0: <String, dynamic>{'fill': 'red'},
          1: <String, dynamic>{'fill': 'red'},
          2: <String, dynamic>{'fill': 'blue'},
        },
        1: {
          1: <String, dynamic>{'fontSize': 20},
        },
      };
      final ranges = stylesToArray(styles, text);
      expect(ranges, [
        {
          'start': 0,
          'end': 2,
          'style': {'fill': 'red'},
        },
        {
          'start': 2,
          'end': 3,
          'style': {'fill': 'blue'},
        },
        {
          'start': 4,
          'end': 5,
          'style': {'fontSize': 20},
        },
      ]);
      expect(stylesFromArray(ranges, text), styles);
      // JSON-like object form
      expect(
          stylesFromArray({
            '0': {
              '1': {'fill': 'red'},
            },
          }, text),
          {
            0: {
              1: {'fill': 'red'},
            },
          });
    });
  });

  group('pick', () {
    test('picks from maps', () {
      expect(pick({'a': 1, 'b': 2, 'c': null}, ['a', 'c', 'd']),
          {'a': 1, 'c': null});
    });
  });

  group('cache / config / env', () {
    test('getFontCache and clearFontCache', () {
      final c = Cache();
      final fc = c.getFontCache(
          {'fontFamily': 'Arial', 'fontStyle': 'normal', 'fontWeight': 400});
      fc['a'] = 10;
      expect(c.charWidthsCache['arial']!['normal_400']!['a'], 10);
      expect(
          identical(
              c.getFontCache({
                'fontFamily': 'ARIAL',
                'fontStyle': 'NORMAL',
                'fontWeight': '400',
              }),
              fc),
          isTrue);
      c.clearFontCache('Arial');
      expect(c.charWidthsCache.containsKey('arial'), isFalse);
      c.getFontCache(
          {'fontFamily': 'x', 'fontStyle': 'normal', 'fontWeight': 'bold'});
      c.clearFontCache();
      expect(c.charWidthsCache, isEmpty);
    });
    test('limitDimsByArea', () {
      final dims = cache.limitDimsByArea(1);
      expect(dims, [1448, 1448]);
    });
    test('config', () {
      config.configure({'NUM_FRACTION_DIGITS': 2, 'devicePixelRatio': 3});
      expect(config.NUM_FRACTION_DIGITS, 2);
      expect(getDevicePixelRatio(), 3);
      config.addFonts({'a': 'a.ttf', 'b': 'b.ttf'});
      config.removeFonts(['a']);
      expect(config.fontPaths, {'b': 'b.ttf'});
      config.clearFonts();
      expect(config.fontPaths, isEmpty);
      config.restoreDefaults();
      expect(config.NUM_FRACTION_DIGITS, 4);
      expect(config.devicePixelRatio, isNull);
      expect(getDevicePixelRatio(), greaterThanOrEqualTo(1));
    });
    test('env / dom', () {
      expect(getFabricDocument(), isNotNull);
      final canvas = createCanvasElement();
      canvas.width = 10;
      canvas.height = 20;
      final copy = copyCanvasElement(canvas);
      expect(copy.width, 10);
      expect(copy.height, 20);
      final sized = createCanvasElementFor(TSize(width: 3, height: 4));
      expect(sized.width, 3);
      expect(isHTMLCanvas(canvas), isTrue);
      expect(isHTMLCanvas('canvas'), isFalse);
      expect(toDataURL(canvas, 'png'), startsWith('data:image/png'));
    });
  });

  group('projectStrokeOnPoints', () {
    test('projects a simple open path', () {
      final projections = projectStrokeOnPoints(
        [Point(0, 0), Point(10, 0)],
        TProjectStrokeOnPointsOptions(
          strokeWidth: 2,
          strokeLineCap: 'butt',
          strokeLineJoin: 'miter',
          strokeMiterLimit: 4,
          strokeUniform: false,
          scaleX: 1,
          scaleY: 1,
          skewX: 0,
          skewY: 0,
        ),
        true,
      );
      expect(projections.length, 4);
      final ys = projections.map((p) => p.projectedPoint.y.abs()).toSet();
      expect(ys, {1});
    });
    test('projects a closed path with miter', () {
      final projections = projectStrokeOnPoints(
        [Point(0, 0), Point(10, 0), Point(10, 10), Point(0, 10)],
        TProjectStrokeOnPointsOptions(
          strokeWidth: 2,
          strokeLineCap: 'butt',
          strokeLineJoin: 'miter',
          strokeMiterLimit: 4,
          strokeUniform: false,
          scaleX: 1,
          scaleY: 1,
          skewX: 0,
          skewY: 0,
        ),
      );
      final bbox = makeBoundingBoxFromPoints(
          projections.map((p) => p.projectedPoint).toList());
      expect(bbox.left, closeTo(-1, 1e-9));
      expect(bbox.top, closeTo(-1, 1e-9));
      expect(bbox.width, closeTo(12, 1e-9));
      expect(bbox.height, closeTo(12, 1e-9));
    });
  });
}
