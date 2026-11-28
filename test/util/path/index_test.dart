// Port of fabric.js `src/util/path/index.spec.ts`.
@TestOn('browser')
library;

import 'dart:convert';

import 'package:fabric_dart/src/shapes/path.dart';
import 'package:fabric_dart/src/util/misc/to_fixed.dart';
import 'package:fabric_dart/src/util/path/index.dart';
import 'package:test/test.dart';

import 'index_snapshots.dart';

/// Converts a vitest (pretty-format) snapshot into JSON-like Dart data.
Object? snapshot(String name) {
  final raw = pathSnapshots[name]!
      .replaceAll('[Function]', '"[Function]"')
      .replaceAllMapped(RegExp(r',(\s*[\]\}])'), (m) => m.group(1)!);
  return jsonDecode(raw);
}

Map<String, dynamic> infoToMap(TPathSegmentInfo info) => {
      if (info is TCurveInfo) 'angleFinder': '[Function]',
      if (info.command != null) 'command': info.command,
      if (info is TEndPathInfo) 'destX': info.destX,
      if (info is TEndPathInfo) 'destY': info.destY,
      if (info is TCurveInfo) 'iterator': '[Function]',
      'length': info.length,
      'x': info.x,
      'y': info.y,
    };

void main() {
  group('Path Utils', () {
    group('parsePath', () {
      const path =
          'M 2 5 l 2 -2 L 4 4 h 3 H 9 C 8 3 10 3 10 3 c 1 -1 2 0 1 1 S 8 5 9 7 v 1 s 2 -1 1 2 Q 9 10 10 11 T 12 11 t -1 -1 v 2 T 10 12 S 9 12 7 11 c 0 -1 0 -1 -2 -2 z m 0 2 l 1 0 l 0 1 l -1 0 z M 1 1 a 1 1 30 1 0 2 2 A 2 2 30 1 0 6 6';
      test('can parse path string', () {
        final parsed = parsePath(path);
        expect(
            parsed,
            equals(
                snapshot('Path Utils > parsePath > can parse path string 1')));
        final simplified = makePathSimpler(parsed);
        expect(
          simplified
              .map((c) => [
                    c[0],
                    ...c.skip(1).map((point) => toFixed(point, 6)),
                  ])
              .toList(),
          equals(snapshot('Path Utils > parsePath > can parse path string 2')),
        );
      });
      test('Path written with uncommon scenario', () {
        const path =
            'a10.56 10.56 0 00-1.484-.133a10.56  ,   10.56    0, 0,0-1.484-.133a10.56  ,   10.56    0, 0,0-1.484-.133a1.056e+1  ,   105.6e-1,0,0,0-1.484-.133';
        final parsed = parsePath(path);
        expect(parsed[0], equals(parsed[1]));
        expect(parsed[1], equals(parsed[2]));
        expect(parsed[2], equals(parsed[3]));
        expect(
            parsed,
            equals(snapshot(
                'Path Utils > parsePath > Path written with uncommon scenario 1')));
      });
      test(
          'fabric.util.parsePath can parse arcs correctly when no spaces between flags',
          () {
        const pathWithWeirdArc = 'a10.56 10.56 0 00-1.484-.133';
        final expected = ['a', 10.56, 10.56, 0, 0, 0, -1.484, -0.133];
        final parsed = parsePath(pathWithWeirdArc);
        expect(parsed[0], equals(expected));
      });
      test('stops at a command with missing parameters', () {
        expect(
            parsePath('M 0 0 L 10 10 20'),
            equals([
              ['M', 0, 0],
              ['L', 10, 10],
            ]));
        expect(
            parsePath('M 0 0 L 10 10 C 1 1 2 2 L 5 5'),
            equals([
              ['M', 0, 0],
              ['L', 10, 10],
            ]));
        expect(
            parsePath('M 0 0 h 5 v Z'),
            equals([
              ['M', 0, 0],
              ['h', 5],
            ]));
      });
      test('getPathSegmentsInfo', () {
        final parsed = makePathSimpler(parsePath(path));
        final infos = getPathSegmentsInfo(parsed);
        String f5(double v) => jsToFixed5(v);
        expect(infos[0].length, 0);
        expect(f5(infos[1].length), '2.82843');
        expect(infos[2].length, 1);
        expect(infos[3].length, 3);
        expect(infos[4].length, 2);
        expect(f5(infos[5].length), '2.06242');
        expect(f5(infos[6].length), '2.82832');
        expect(f5(infos[7].length), '4.18970');
        expect(infos[8].length, 1);
        expect(f5(infos[9].length), '3.22727');
        expect(f5(infos[10].length), '1.54026');
        expect(f5(infos[11].length), '2.29556');
      });
      test('fabric.util.getPathSegmentsInfo test Z command', () {
        final parsed = makePathSimpler(parsePath('M 0 0 h 20, v 20 L 0, 20 Z'));
        final infos = getPathSegmentsInfo(parsed);
        expect(infos[0].length, 0);
        expect(infos[1].length, 20);
        expect(infos[2].length, 20);
        expect(infos[3].length, 20);
        expect(infos[4].length, 20);
      });
    });

    test('fabric.util.getRegularPolygonPath', () {
      final penta = getRegularPolygonPath(5, 50);
      final hexa = getRegularPolygonPath(6, 50);
      expect(penta,
          equals(snapshot('Path Utils > fabric.util.getRegularPolygonPath 1')));
      expect(hexa,
          equals(snapshot('Path Utils > fabric.util.getRegularPolygonPath 2')));
    });

    test('fabric.util.joinPath', () {
      final TSimplePathData pathData = [
        ['M', 3.12345678, 2.12345678],
        ['L', 1.00001111, 2.40001111],
        ['Z'],
      ];
      expect(joinPath(pathData, 2), 'M 3.12 2.12 L 1 2.4 Z');
    });

    test('fabric.util.joinPath without rounding', () {
      final TSimplePathData pathData = [
        ['M', 3.12345678, 2.12345678],
        ['L', 1.00001111, 2.40001111],
        ['Z'],
      ];
      expect(joinPath(pathData),
          'M 3.12345678 2.12345678 L 1.00001111 2.40001111 Z');
    });

    group('makePathSimpler', () {
      test('can parse paths that return NaN segments', () {
        final result = makePathSimpler(parsePath(
          'M22,6.58a1.21,1.21,0,0,1-.38-.12c0-.2.12-.2.09-.5l0-.06c0,.09,0,.1-.06,0s-.1-.29-.07-.44.18.19.14-.18c-.07,0-.21-.2-.21,0h.05v.45c0-.16-.07.11-.12-.15,0-.05.06-.05.08-.09s-.11,0-.15-.07l.06.09a.35.35,0,0,1-.16.24h-.06c0-.1-.11-.11-.1-.29s.07.07.05,0c0-.24-.06,0-.11-.21,0,.15-.05.24,0,.41-.05-.1-.07.15-.14,0a.32.32,0,0,1,0,.12s-.05,0-.07.06l0,0s0,0,0,0,0-.21.06-.35h0s.06,0,0,0l0-.1c0-.27.07-.54.09-.66v.14c0-.34.13,0,.14-.27,0,0,0,.07,0,.08s0-.44.14-.23l0,.16a1.17,1.17,0,0,0,0-.32c0,.06,0,.13-.1.1a1.13,1.13,0,0,1,0-.23l0,0v0l0,0a.11.11,0,0,0,0,0,.11.11,0,0,1,0-.06',
        ));
        expect(
            result,
            equals(snapshot(
                'Path Utils > makePathSimpler > can parse paths that return NaN segments 1')));
      });
      test('an arc with a zero radius becomes a line to the endpoint', () {
        expect(
            makePathSimpler(parsePath('M 0 0 A 0 5 0 1 0 10 10')),
            equals([
              ['M', 0, 0],
              ['L', 10, 10],
            ]));
        expect(
            makePathSimpler(parsePath('M 5 5 a 0 0 0 0 1 10 0')),
            equals([
              ['M', 5, 5],
              ['L', 15, 5],
            ]));
      });
      test('an arc that ends where it starts is dropped', () {
        expect(
            makePathSimpler(parsePath('M 0 0 A 5 5 0 1 0 0 0')),
            equals([
              ['M', 0, 0],
            ]));
        expect(
            makePathSimpler(parsePath('M 0 0 A 0 5 0 1 0 0 0')),
            equals([
              ['M', 0, 0],
            ]));
      });
    });

    group('getPathSegmentsInfo', () {
      test('operates as expected', () {
        final data = getPathSegmentsInfo([
          ['M', 50, 50],
          ['Q', 50, 50, 75, 75],
          ['Q', 100, 100, 75, 150],
          ['Q', 50, 200, 225, 175],
          ['Q', 400, 150, 450, 325],
          ['L', 500, 500],
        ]);
        expect(
            data.map(infoToMap).toList(),
            equals(snapshot(
                'Path Utils > getPathSegmentsInfo > operates as expected 1')));
      });
    });

    group('transformPath', () {
      test('can scale a path by 2', () {
        expect(transformPath, isA<Function>());

        final path = Path('M 100 100 L 200 100 L 170 200 z');
        final oldPath = path.path;
        final newPath = transformPath(path.path, [2, 0, 0, 2, 0, 0]);

        expect(joinPath(oldPath), 'M 100 100 L 200 100 L 170 200 Z');
        expect(joinPath(newPath), 'M 200 200 L 400 200 L 340 400 Z');
      });

      test('can apply a generic transform', () {
        final path = Path('M 100 100 L 200 100 L 170 200 z');
        final oldPath = path.path;
        final newPath =
            transformPath(path.path, [1, 2, 3, 4, 5, 6], path.pathOffset);

        expect(joinPath(oldPath), 'M 100 100 L 200 100 L 170 200 Z');
        expect(joinPath(newPath), 'M -195 -294 L -95 -94 L 175 246 Z');
      });
    });
  });

  // Dart-only checks written during the port phase (no TS counterpart).
  group('port extras (sem equivalente TS)', () {
    test('getPointOnPath returns points along a line', () {
      final p = getPointOnPath([
        ['M', 0, 0],
        ['L', 10, 0],
      ], 5)!;
      expect(p.x, 5);
      expect(p.y, 0);
      expect(p.angle, 0);
    });

    test('getBoundsOfCurve straight curve', () {
      final b = getBoundsOfCurve(0, 0, 1, 1, 2, 2, 3, 3);
      expect([b[0].x, b[0].y, b[1].x, b[1].y], [0, 0, 3, 3]);
    });
  });
}

/// JS `number.toFixed(5)`.
String jsToFixed5(double v) => v.toStringAsFixed(5);
