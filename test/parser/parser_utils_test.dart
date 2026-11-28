// Port of fabric.js `src/parser/constants.spec.ts`,
// `src/parser/parseTransformAttribute.fuzz.spec.ts` (fast-check replaced by a
// seeded random generator) and unit checks of the small parser helpers.
@TestOn('browser')
library;

import 'dart:math' as math;

import 'package:fabric_dart/src/parser/constants.dart';
import 'package:fabric_dart/src/parser/js_compat.dart';
import 'package:fabric_dart/src/parser/normalize_attr.dart';
import 'package:fabric_dart/src/parser/parse_points_attribute.dart';
import 'package:fabric_dart/src/parser/parse_style_string.dart';
import 'package:fabric_dart/src/parser/parse_transform_attribute.dart';
import 'package:fabric_dart/src/parser/percent.dart';
import 'package:fabric_dart/src/parser/selector_matches.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

void main() {
  group('reViewBoxAttrValue', () {
    test('can detect valid viewbox', () {
      expect(reViewBoxAttrValue.hasMatch('0 0 408 1'), true);
      final parsed = reViewBoxAttrValue.firstMatch('0 0 408 1')!;
      expect(parsed.group(1), '0');
      expect(parsed.group(2), '0');
      expect(parsed.group(3), '408');
      expect(parsed.group(4), '1');
    });
    test('can detect valid viewbox 2', () {
      expect(reViewBoxAttrValue.hasMatch('0.2 -0.0 -408.3 1'), true);
      final parsed = reViewBoxAttrValue.firstMatch('0.2 -0.0 -408.3 1')!;
      expect(parsed.group(1), '0.2');
      expect(parsed.group(2), '-0.0');
      expect(parsed.group(3), '-408.3');
      expect(parsed.group(4), '1');
    });
    test('can detect invalid viewbox missing one number', () {
      expect(reViewBoxAttrValue.hasMatch('0 0 408'), false);
    });
    test('can detect invalid viewbox with extra numbers', () {
      expect(reViewBoxAttrValue.hasMatch('0 0 408 1 1'), false);
    });
    test('viewbox with mixed separator', () {
      expect(reViewBoxAttrValue.hasMatch('0,0 100,50'), true);
      final parsed = reViewBoxAttrValue.firstMatch('0,0 100,50')!;
      expect(parsed.group(1), '0');
      expect(parsed.group(2), '0');
      expect(parsed.group(3), '100');
      expect(parsed.group(4), '50');
    });
  });

  group('js_compat', () {
    test('parseFloat', () {
      expect(parseFloat('10px'), 10);
      expect(parseFloat(' -.5e1abc'), -5);
      expect(parseFloat('1.'), 1);
      expect(parseFloat('abc').isNaN, true);
      expect(parseFloat('Infinity'), double.infinity);
      expect(parseFloat(null).isNaN, true);
    });
    test('jsNumToString', () {
      expect(jsNumToString(1.0), '1');
      expect(jsNumToString(-0.0), '0');
      expect(jsNumToString(1.5), '1.5');
      expect(jsNumToString(1e21), '1e+21');
      expect(jsNumToString(1e-7), '1e-7');
      expect(jsNumToString(double.nan), 'NaN');
    });
  });

  group('small helpers', () {
    test('normalizeAttr', () {
      expect(normalizeAttr('cx'), 'left');
      expect(normalizeAttr('stroke-width'), 'strokeWidth');
      expect(normalizeAttr('unknown'), 'unknown');
    });
    test('parseStyleString', () {
      final o = <String, dynamic>{};
      parseStyleString('Fill: red; stroke : blue; ;', o);
      expect(o, {'fill': 'red', 'stroke': 'blue'});
    });
    test('parsePointsAttribute', () {
      final points = parsePointsAttribute('1,2 3 4');
      expect(points.map((p) => [p.x, p.y]).toList(), [
        [1, 2],
        [3, 4],
      ]);
      expect(parsePointsAttribute(null), isEmpty);
    });
    test('parsePercent / isPercent', () {
      expect(isPercent('50%'), true);
      expect(isPercent('50'), false);
      expect(parsePercent('50%'), 0.5);
      expect(parsePercent('2'), 1);
      expect(parsePercent(0.3), 0.3);
      expect(parsePercent(null, 1), 1);
    });
    test('selectorMatches', () {
      final el = web.document.createElementNS(svgNS, 'rect');
      el.setAttribute('id', 'a');
      el.setAttribute('class', 'b c');
      expect(selectorMatches(el, 'rect'), true);
      expect(selectorMatches(el, 'rect#a'), true);
      expect(selectorMatches(el, '.c'), true);
      expect(selectorMatches(el, 'rect.d'), false);
    });
  });

  group('parseTransformAttribute', () {
    test('basic transforms', () {
      expect(parseTransformAttribute('translate(10 20)'), [1, 0, 0, 1, 10, 20]);
      expect(parseTransformAttribute('scale(2)'), [2, 0, 0, 2, 0, 0]);
      expect(parseTransformAttribute('matrix(1,2,3,4,5,6)'), [1, 2, 3, 4, 5, 6]);
      expect(parseTransformAttribute(''), [1, 0, 0, 1, 0, 0]);
      expect(parseTransformAttribute('garbage'), [1, 0, 0, 1, 0, 0]);
    });

    // Port of the fast-check property tests with a seeded generator.
    final rnd = math.Random(42);
    double coordinate() => (rnd.nextInt(16001) - 8000) / 8;
    double angle() => rnd.nextBool()
        ? const [-180.0, -90.0, 0.0, 90.0, 180.0][rnd.nextInt(5)]
        : (rnd.nextInt(721) - 360).toDouble();
    double scale() => (rnd.nextInt(65) - 32) / 8;
    List<double> pivot() {
      switch (rnd.nextInt(3)) {
        case 0:
          return [coordinate(), coordinate()];
        case 1:
          return [0, coordinate()];
        default:
          return [coordinate(), 0];
      }
    }

    MapEntry<String, List<double>> transform() {
      switch (rnd.nextInt(8)) {
        case 0:
          return MapEntry('translate', [coordinate(), coordinate()]);
        case 1:
          return MapEntry('translate', [coordinate()]);
        case 2:
          return MapEntry('scale', [scale(), scale()]);
        case 3:
          return MapEntry('scale', [scale()]);
        case 4:
          return MapEntry('rotate', [angle(), ...pivot()]);
        case 5:
          return MapEntry('rotate', [angle()]);
        case 6:
          return MapEntry(rnd.nextBool() ? 'skewX' : 'skewY',
              [(rnd.nextInt(91) - 45).toDouble()]);
        default:
          return MapEntry('matrix',
              [scale(), scale(), scale(), scale(), coordinate(), coordinate()]);
      }
    }

    XY apply(MapEntry<String, List<double>> t, XY p) {
      final args = t.value;
      double? at(int i) => i < args.length ? args[i] : null;
      final a = args[0], x = p.x, y = p.y;
      switch (t.key) {
        case 'translate':
          return Point(x + a, y + (at(1) ?? 0));
        case 'scale':
          return Point(x * a, y * (at(1) ?? a));
        case 'rotate':
          final radians = (a * math.pi) / 180,
              cos = math.cos(radians),
              sin = math.sin(radians),
              cx = at(1) ?? 0,
              cy = at(2) ?? 0;
          return Point(cx + (x - cx) * cos - (y - cy) * sin,
              cy + (x - cx) * sin + (y - cy) * cos);
        case 'skewX':
          return Point(x + y * math.tan((a * math.pi) / 180), y);
        case 'skewY':
          return Point(x, y + x * math.tan((a * math.pi) / 180));
        default:
          return Point(a * x + args[2] * y + args[4],
              args[1] * x + args[3] * y + args[5]);
      }
    }

    String spell(double n, String notation) {
      if (notation == 'exponent') {
        final s = n.toStringAsExponential();
        return s;
      }
      final str = jsNumToString(n);
      return notation == 'signed' && n >= 0 ? '+$str' : str;
    }

    test(
        'parsed sequences match independently applied operations across numeric spellings',
        () {
      for (var run = 0; run < 1000; run++) {
        final operations =
            List.generate(rnd.nextInt(7), (_) => transform());
        final pv = pivot();
        final separator = const [' ', ',', '\t', ',\n'][rnd.nextInt(4)];
        final notation =
            const ['decimal', 'exponent', 'signed'][rnd.nextInt(3)];
        final input = operations
            .map((t) =>
                '${t.key} ( ${t.value.map((n) => spell(n, notation)).join(separator)} )')
            .join(separator);
        final matrix = parseTransformAttribute(input);
        final actual = Point(pv[0], pv[1]).transform(matrix);
        XY expected = Point(pv[0], pv[1]);
        for (final op in operations.reversed) {
          expected = apply(op, expected);
        }
        expect(matrix.every((v) => v.isFinite), true, reason: input);
        expect(actual.x, closeTo(expected.x, 5e-7), reason: input);
        expect(actual.y, closeTo(expected.y, 5e-7), reason: input);
      }
    });

    test('rotation keeps its pivot fixed, including pivots on either axis', () {
      final examples = <List<double>>[
        [1, 0, 0.125],
        [1, 0.125, 0],
        for (var i = 0; i < 1000; i++) [angle(), ...pivot()],
      ];
      for (final e in examples) {
        final x = e[1], y = e[2];
        final rotated = Point(x, y).transform(parseTransformAttribute(
            'rotate(${jsNumToString(e[0])} ${jsNumToString(x)} ${jsNumToString(y)})'));
        expect(rotated.x, closeTo(x, 5e-8));
        expect(rotated.y, closeTo(y, 5e-8));
      }
    });

    test('omitted arguments match their explicit defaults', () {
      for (var run = 0; run < 1000; run++) {
        final x = jsNumToString(coordinate()),
            s = jsNumToString(scale()),
            a = jsNumToString(angle());
        final shorthand =
            parseTransformAttribute('translate($x) scale($s) rotate($a)');
        final explicit = parseTransformAttribute(
            'translate($x 0) scale($s $s) rotate($a 0 0)');
        for (var i = 0; i < 6; i++) {
          expect(shorthand[i], closeTo(explicit[i], 5e-8));
        }
      }
    });
  });
}
