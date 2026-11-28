// Port of fabric.js `src/parser/parseTransformAttribute.fuzz.spec.ts`.
//
// fast-check is replaced by a pseudo-random generator with a fixed seed and
// the same arbitraries (ranges/choices) and properties; every property runs
// at least 1000 times (`numRuns: 1000` in the TS).
@TestOn('browser')
library;

import 'dart:math' as math;

import 'package:fabric_dart/src/parser/js_compat.dart';
import 'package:fabric_dart/src/parser/parse_transform_attribute.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:test/test.dart';

/// vitest `toBeCloseTo(expected, numDigits)`: `|a - e| < 10^-numDigits / 2`.
Matcher toBeCloseTo(num expected, int numDigits) =>
    closeTo(expected, math.pow(10, -numDigits) / 2);

class _Transform {
  _Transform(this.name, this.args);
  final String name;
  final List<double> args;
}

const _numRuns = 1000;

void main() {
  final rnd = math.Random(20240601);

  int integer(int min, int max) => min + rnd.nextInt(max - min + 1);
  T constantFrom<T>(List<T> values) => values[rnd.nextInt(values.length)];

  double coordinate() => integer(-8000, 8000) / 8;
  double angle() => rnd.nextBool()
      ? constantFrom(const [-180.0, -90.0, 0.0, 90.0, 180.0])
      : integer(-360, 360).toDouble();
  double scale() => integer(-32, 32) / 8;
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

  _Transform transform() {
    switch (rnd.nextInt(8)) {
      case 0:
        return _Transform('translate', [coordinate(), coordinate()]);
      case 1:
        return _Transform('translate', [coordinate()]);
      case 2:
        return _Transform('scale', [scale(), scale()]);
      case 3:
        return _Transform('scale', [scale()]);
      case 4:
        final a = angle();
        final p = pivot();
        return _Transform('rotate', [a, p[0], p[1]]);
      case 5:
        return _Transform('rotate', [angle()]);
      case 6:
        return _Transform(constantFrom(const ['skewX', 'skewY']),
            [integer(-45, 45).toDouble()]);
      default:
        return _Transform('matrix',
            [scale(), scale(), scale(), scale(), coordinate(), coordinate()]);
    }
  }

  // Apply each operation directly, without Fabric's matrix constructors or
  // multiplication.
  XY apply(_Transform t, XY p) {
    final args = t.args;
    double? at(int i) => i < args.length ? args[i] : null;
    final a = args[0], x = p.x, y = p.y;
    switch (t.name) {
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
      default: // matrix
        return Point(
            a * x + args[2] * y + args[4], args[1] * x + args[3] * y + args[5]);
    }
  }

  /// JS `String(n)` / `n.toExponential()`.
  String spell(double n, String notation) {
    if (notation == 'exponent') return n.toStringAsExponential();
    final str = jsNumToString(n);
    return notation == 'signed' && n >= 0 ? '+$str' : str;
  }

  group('SVG transform property tests', () {
    test(
        'parsed sequences match independently applied operations across numeric spellings',
        () {
      for (var run = 0; run < _numRuns; run++) {
        final operations =
            List.generate(rnd.nextInt(7), (_) => transform()); // maxLength 6
        final pv = pivot();
        final separator = constantFrom(const [' ', ',', '\t', ',\n']);
        final notation = constantFrom(const ['decimal', 'exponent', 'signed']);
        final input = operations
            .map((t) =>
                '${t.name} ( ${t.args.map((n) => spell(n, notation)).join(separator)} )')
            .join(separator);
        final matrix = parseTransformAttribute(input);
        final actual = Point(pv[0], pv[1]).transform(matrix);
        XY expected = Point(pv[0], pv[1]);
        for (final op in operations.reversed) {
          expected = apply(op, expected);
        }
        expect(matrix.every((v) => v.isFinite), true, reason: input);
        expect(actual.x, toBeCloseTo(expected.x, 7), reason: input);
        expect(actual.y, toBeCloseTo(expected.y, 7), reason: input);
      }
    });

    test('rotation keeps its pivot fixed, including pivots on either axis', () {
      final examples = <List<double>>[
        [1, 0, 0.125],
        [1, 0.125, 0],
        for (var i = 0; i < _numRuns; i++) [angle(), ...pivot()],
      ];
      for (final e in examples) {
        final x = e[1], y = e[2];
        final input = 'rotate(${jsNumToString(e[0])} ${jsNumToString(x)} '
            '${jsNumToString(y)})';
        final rotated = Point(x, y).transform(parseTransformAttribute(input));
        expect(rotated.x, toBeCloseTo(x, 8), reason: input);
        expect(rotated.y, toBeCloseTo(y, 8), reason: input);
      }
    });

    test('omitted arguments match their explicit defaults', () {
      for (var run = 0; run < _numRuns; run++) {
        final x = jsNumToString(coordinate()),
            s = jsNumToString(scale()),
            a = jsNumToString(angle());
        final shorthand =
            parseTransformAttribute('translate($x) scale($s) rotate($a)');
        final explicit = parseTransformAttribute(
            'translate($x 0) scale($s $s) rotate($a 0 0)');
        for (var i = 0; i < shorthand.length; i++) {
          expect(shorthand[i], toBeCloseTo(explicit[i], 8));
        }
      }
    });
  });
}
