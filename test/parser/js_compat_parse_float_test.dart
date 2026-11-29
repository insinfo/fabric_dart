// Dart-only test (no TS spec): `parseFloat` / `jsNumber` of
// `lib/src/parser/js_compat.dart` are hand written scanners that must keep the
// exact semantics of JS `parseFloat` (checked against the browser's own
// `parseFloat`) and `parsePath` must keep the results of the regex based
// implementation of fabric.js (`rePathCommand` + `reNum`).
@TestOn('browser')
library;

import 'dart:js_interop';
import 'dart:math' as math;

import 'package:fabric_dart/src/parser/constants.dart' show reNum;
import 'package:fabric_dart/src/parser/js_compat.dart';
import 'package:fabric_dart/src/util/path/index.dart';
import 'package:test/test.dart';

@JS('parseFloat')
external double _nativeParseFloat(String value);

@JS('Number')
external double _nativeNumber(String value);

/// Same value, `-0` and `NaN` included.
Matcher _sameAs(double expected) => predicate<double>(
      (v) => expected.isNaN
          ? v.isNaN
          : v == expected && v.isNegative == expected.isNegative,
      'same double as $expected',
    );

void _expectNative(String s) {
  expect(parseFloat(s), _sameAs(_nativeParseFloat(s)), reason: '"$s"');
}

// Former regex based implementation of `parsePath` (reference).
final RegExp _rePathCmdAll = RegExp(rePathCommand, caseSensitive: false);
final RegExp _reArc = RegExp(reArcCommandPoints);
final RegExp _reMyNum = RegExp(reNum, caseSensitive: false);
const Map<String, int> _commandLengths = {
  'm': 2,
  'l': 2,
  'h': 1,
  'v': 1,
  'c': 6,
  's': 4,
  'q': 4,
  't': 2,
  'a': 7,
};
const Map<String, String> _repeated = {'m': 'l', 'M': 'L'};

List<List<Object>> _referenceParsePath(String pathString) {
  final chain = <List<Object>>[];
  for (final m in _rePathCmdAll.allMatches(pathString)) {
    final matchStr = m.group(0)!;
    final letter = matchStr[0];
    if (letter == 'z' || letter == 'Z') {
      chain.add(<Object>[letter]);
      continue;
    }
    final len = _commandLengths[letter.toLowerCase()]!;
    var params = <String>[];
    if (letter == 'a' || letter == 'A') {
      for (final out in _reArc.allMatches(matchStr)) {
        for (var g = 1; g <= out.groupCount; g++) {
          params.add(out.group(g)!);
        }
      }
    } else {
      params = _reMyNum.allMatches(matchStr).map((m) => m.group(0)!).toList();
    }
    final total = params.length;
    final correct = total - (total % len);
    for (var i = 0; i < correct; i += len) {
      final t = _repeated[letter];
      final cmd = <Object>[i > 0 && t != null ? t : letter];
      for (var j = 0; j < len; j++) {
        cmd.add(_nativeParseFloat(params[i + j]));
      }
      chain.add(cmd);
    }
    if (correct < total || total == 0) return chain;
  }
  return chain;
}

void main() {
  group('parseFloat (JS semantics)', () {
    test('edge cases match the native parseFloat', () {
      const cases = <String>[
        '',
        ' ',
        '0',
        '-0',
        '+0',
        '-0.0',
        '00012',
        '1',
        '-1',
        '+1',
        '1.5',
        '.5',
        '-.5',
        '+.5',
        '5.',
        '-5.',
        '.',
        '-.',
        '+',
        '-',
        '+-1',
        '--1',
        '1e5',
        '1E5',
        '1e+5',
        '1e-5',
        '1e',
        '1e+',
        '1e-',
        '1ex',
        '1.e3',
        '.5e-3',
        '5.e',
        '1.2.3',
        '1..2',
        '12px',
        '10%',
        '  42',
        '\t\n\r 3',
        '  7',
        '﻿8',
        ' 9',
        ' 9',
        '　1',
        '  2',
        '  3',
        ' 4',
        ' 5',
        ' 6',
        '\u00856',
        '᠎5',
        'Infinity',
        '-Infinity',
        '+Infinity',
        'Infinityx',
        'infinity',
        'Infinit',
        'NaN',
        '-NaN',
        'abc',
        'x1',
        '0x10',
        '0b1',
        '1_000',
        '123456789012345678901234567890',
        '0.1',
        '0.2',
        '0.3',
        '0.30000000000000004',
        '9007199254740993',
        '9007199254740992.5',
        '1.7976931348623157e308',
        '1.7976931348623159e308',
        '2e308',
        '5e-324',
        '2e-324',
        '3e-324',
        '1e-400',
        '0e99999',
        '1e99999',
        '1e-99999',
        '123.456e-7',
        '0.000001',
        '1e21',
        '1e22',
        '1e23',
        '123456789012345',
        '1234567890123456',
        '12345678901234567',
        '0.000000000000000000000000001',
        '4.35',
        '0.1e1',
        '100e-2',
        '2.2250738585072011e-308',
        '2.2250738585072014e-308',
        '89255.0e-22',
        '8.9255e-18',
        '7.038531e-26',
        '1.0000000000000002',
        '0.9999999999999999',
        '-1.5e-3px',
        '3.14abc',
        '1e1e1',
        '1-2',
        '  -  1',
        '٣',
        '１',
      ];
      for (final s in cases) {
        _expectNative(s);
      }
    });

    test('numbers and other values', () {
      expect(parseFloat(3), _sameAs(3));
      expect(parseFloat(-0.0), _sameAs(-0.0));
      expect(parseFloat(null), _sameAs(double.nan));
      expect(parseFloat(true), _sameAs(double.nan));
      expect(parseFloat(_Str(' 2.5em')), _sameAs(2.5));
    });

    test('random literals match the native parseFloat', () {
      final rnd = math.Random(20261129);
      const alphabet = '0123456789..eE+-  x';
      String digits(int n) =>
          List.generate(n, (_) => '${rnd.nextInt(10)}').join();
      for (var k = 0; k < 20000; k++) {
        final String s;
        switch (rnd.nextInt(4)) {
          case 0:
            // free form garbage made of numeric characters
            s = List.generate(
              1 + rnd.nextInt(12),
              (_) => alphabet[rnd.nextInt(alphabet.length)],
            ).join();
            break;
          case 1:
            // well formed literal with many digits / large exponents
            s = '${rnd.nextBool() ? '-' : ''}${digits(rnd.nextInt(25))}.'
                '${digits(rnd.nextInt(25))}e${rnd.nextBool() ? '-' : ''}'
                '${rnd.nextInt(400)}';
            break;
          case 2:
            // typical SVG coordinate
            s = '${(rnd.nextDouble() * 2000 - 1000).toStringAsFixed(rnd.nextInt(8))}'
                '${rnd.nextBool() ? '' : 'px'}';
            break;
          default:
            // random double printed by the platform
            final d = (rnd.nextDouble() - 0.5) *
                math.pow(10, rnd.nextInt(60) - 30).toDouble();
            s = d.toString();
        }
        _expectNative(s);
      }
    });
  });

  group('jsNumber (JS Number semantics for decimals)', () {
    test('edge cases', () {
      const cases = <String>[
        '1',
        ' 1 ',
        '-1.5',
        '.5',
        '5.',
        '1e3',
        '1e',
        '1px',
        'Infinity',
        '-Infinity',
        'abc',
        '1 2',
        '+.5e-2',
        '\t7\n',
        '.',
      ];
      for (final s in cases) {
        expect(jsNumber(s), _sameAs(_nativeNumber(s)), reason: '"$s"');
      }
      expect(jsNumber(''), _sameAs(0));
      expect(jsNumber('   '), _sameAs(0));
      expect(jsNumber(null), _sameAs(0));
      expect(jsNumber(true), _sameAs(1));
      expect(jsNumber(2), _sameAs(2));
    });
  });

  group('parsePath scanner', () {
    test('matches the regex based implementation', () {
      final samples = <String>[
        'M 3 4 Q 3 5 2 1 4 0 Q 9 12 2 1 4 0',
        'M10,10L20,20z m 5 5 l 1 1 2 2 3 3 Z',
        'M-1.5-2.5.5.5l1e2-1e-2 3.e1 .1.2.3',
        'M 0 0 L 10',
        'garbage M 1 2 x L 3 4',
        'M1 2 H 3 4 5 V 6 7 C 1 2 3 4 5 6 7 8 9 10 11 12 S 1 2 3 4 T 1 2',
        'M 0 0 A 10 10 0 0 1 20 20 a5 5 0 1120 20',
        'M 0 0 A 10 10 0 01 20 20 10 10 0 1 0 5 5',
        'M+-1 2 L--3 4e 5E+ 6',
        'M 1 2 Infinity 3 4',
        '',
        'Z',
        'zzM1 1',
      ];
      final rnd = math.Random(42);
      const alphabet = 'MmLlHhVvCcSsQqTtAaZz0123456789.,-+eE  \n';
      for (var k = 0; k < 3000; k++) {
        samples.add(
          List.generate(
            rnd.nextInt(60),
            (_) => alphabet[rnd.nextInt(alphabet.length)],
          ).join(),
        );
      }
      for (final s in samples) {
        final actual = parsePath(s);
        final expected = _referenceParsePath(s);
        expect(actual.length, expected.length, reason: '"$s"');
        for (var i = 0; i < actual.length; i++) {
          expect(actual[i].length, expected[i].length, reason: '"$s"');
          expect(actual[i][0], expected[i][0], reason: '"$s"');
          for (var j = 1; j < actual[i].length; j++) {
            expect(
              actual[i][j] as double,
              _sameAs(expected[i][j] as double),
              reason: '"$s" [$i][$j]',
            );
          }
        }
      }
    });
  });
}

class _Str {
  _Str(this.value);
  final String value;
  @override
  String toString() => value;
}
