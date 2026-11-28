// Port of fabric.js `src/util/path/index.fuzz.spec.ts`.
// fast-check is replaced by a seeded `math.Random` generator with the same
// arbitraries and properties (`numRuns: 1000`).
@TestOn('browser')
library;

import 'dart:math' as math;

import 'package:fabric_dart/src/parser/js_compat.dart';
import 'package:fabric_dart/src/util/path/index.dart';
import 'package:test/test.dart';

const runs = 1000;

void main() {
  final rnd = math.Random(7);
  T pick<T>(List<T> l) => l[rnd.nextInt(l.length)];

  group('SVG path property tests', () {
    // Binary fractions keep equivalent decimal and exponent spellings exact.
    double coordinate() => (rnd.nextInt(16001) - 8000) / 8;
    double radius() => rnd.nextInt(8001) / 8;
    List<double> point() => [coordinate(), coordinate()];
    List<Object> move() => [
          pick(['M', 'm']),
          coordinate(),
          coordinate()
        ];
    List<Object> arc() => [
          pick(['A', 'a']),
          radius(),
          radius(),
          coordinate(),
          pick([0.0, 1.0]),
          pick([0.0, 1.0]),
          coordinate(),
          coordinate(),
        ];
    List<Object> command() {
      switch (rnd.nextInt(7)) {
        case 0:
          return move();
        case 1:
          return [
            pick(['L', 'l', 'T', 't']),
            coordinate(),
            coordinate()
          ];
        case 2:
          return [
            pick(['H', 'h', 'V', 'v']),
            coordinate()
          ];
        case 3:
          return [
            pick(['C', 'c']),
            for (var i = 0; i < 6; i++) coordinate(),
          ];
        case 4:
          return [
            pick(['S', 's', 'Q', 'q']),
            for (var i = 0; i < 4; i++) coordinate(),
          ];
        case 5:
          return arc();
        default:
          return [
            pick(['Z', 'z'])
          ];
      }
    }

    List<List<Object>> path() =>
        [move(), for (var i = rnd.nextInt(31); i > 0; i--) command()];
    String separator() => pick([' ', ',', '\t', '\n', ',\n']);

    test('parses equivalent numeric spellings and separators', () {
      for (var run = 0; run < runs; run++) {
        final commands = path();
        final sep = separator();
        final notation = pick(['decimal', 'exponent', 'signed']);
        final input = commands.map((c) {
          final letter = c[0] as String;
          final args = c.skip(1).cast<double>().toList();
          final numbers = <String>[];
          for (var index = 0; index < args.length; index++) {
            final n = args[index];
            if ((letter == 'A' || letter == 'a') &&
                (index == 3 || index == 4)) {
              numbers.add(jsNumToString(n));
            } else if (notation == 'exponent') {
              numbers.add(n.toStringAsExponential());
            } else {
              numbers.add(notation == 'signed' && n >= 0
                  ? '+${jsNumToString(n)}'
                  : jsNumToString(n));
            }
          }
          return letter + numbers.join(sep);
        }).join('');
        expect(parsePath(input), equals(commands), reason: input);
      }
    });

    test('treats repeated move coordinates as line commands', () {
      for (var run = 0; run < runs; run++) {
        final letter = pick(['M', 'm']);
        final points = List.generate(2 + rnd.nextInt(29), (_) => point());
        final sep = separator();
        final input =
            letter + points.expand((p) => p).map(jsNumToString).join(sep);
        expect(
          parsePath(input),
          equals([
            for (var i = 0; i < points.length; i++)
              [
                i == 0
                    ? letter
                    : letter == 'M'
                        ? 'L'
                        : 'l',
                points[i][0],
                points[i][1],
              ],
          ]),
          reason: input,
        );
      }
    });

    test('parses adjacent arc flags and coordinates', () {
      for (var run = 0; run < runs; run++) {
        final c = arc();
        final s = c.skip(1).map((v) => jsNumToString(v as double)).toList();
        final x = c[6] as double;
        final endX = x < 0 ? s[5] : ' ${s[5]}';
        final input =
            'M0 0${c[0]}${s[0]} ${s[1]} ${s[2]} ${s[3]}${s[4]}$endX ${s[6]}';
        expect(
            parsePath(input),
            equals([
              ['M', 0, 0],
              c
            ]),
            reason: input);
      }
    });

    test('resets relative coordinates to the subpath start after closing', () {
      for (var run = 0; run < runs; run++) {
        final start = point();
        final offsets = List.generate(rnd.nextInt(31), (_) => point());
        final d = point();
        var x = start[0], y = start[1];
        final expected = [
          ['M', start[0], start[1]],
          ...offsets.map((o) {
            x += o[0];
            y += o[1];
            return ['L', x, y];
          }),
          ['Z'],
          ['L', start[0] + d[0], start[1] + d[1]],
        ];
        String n(double v) => jsNumToString(v);
        final input =
            'M${n(start[0])} ${n(start[1])}${offsets.map((o) => 'l${n(o[0])} ${n(o[1])}').join('')}zl${n(d[0])} ${n(d[1])}';
        expect(makePathSimpler(parsePath(input)), equals(expected),
            reason: input);
      }
    });

    test('preserves simplified paths through serialization and parsing', () {
      for (var run = 0; run < runs; run++) {
        final simplified = makePathSimpler(path());
        expect(makePathSimpler(parsePath(joinPath(simplified))),
            equals(simplified));
      }
    });

    test(
        'produces finite coordinates and nonnegative lengths for bounded paths',
        () {
      for (var run = 0; run < runs; run++) {
        final simplified = makePathSimpler(path());
        for (final c in simplified) {
          expect(c.skip(1).every((v) => (v as double).isFinite), true);
        }
        for (final info in getPathSegmentsInfo(simplified)) {
          expect([info.x, info.y, info.length].every((v) => v.isFinite), true);
          expect(info.length, greaterThanOrEqualTo(0));
        }
      }
    });
  });
}
