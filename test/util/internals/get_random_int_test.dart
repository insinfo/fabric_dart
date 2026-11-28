// Port of fabric.js `src/util/internals/getRandomInt.test.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/util/internals/get_random_int.dart';
import 'package:test/test.dart';

void main() {
  // TS replaces `globalThis.Math.random`; the port exposes the replaceable
  // `mathRandom` source.
  final originalMathRandom = mathRandom;

  group('getRandomInt', () {
    var mockValue = 0.1;
    setUp(() {
      mockValue = 0.1;
      mathRandom = () => mockValue;
    });
    tearDown(() {
      mathRandom = originalMathRandom;
    });

    test('return a number between min and max', () {
      mockValue = 0.1;
      final semiRandom = getRandomInt(0, 10);
      expect(semiRandom, 1);
    });
    test('it could return min', () {
      mockValue = 0;
      final semiRandom = getRandomInt(4, 9);
      expect(semiRandom, 4);
    });
    test('it can return max when approaching 1', () {
      mockValue = 0.999999999999999;
      final semiRandom = getRandomInt(4, 9);
      expect(semiRandom, 9);
    });
    test('thanks to js sillyness could also go out of bounds', () {
      // 0.9999999999999999999 is parsed as 1.0 (double precision)
      mockValue = 0.9999999999999999999;
      final semiRandom = getRandomInt(4, 9);
      expect(semiRandom, 10);
    });

    test('generates random integers within specified range', () {
      mathRandom = originalMathRandom;

      final randomInts = <double>[];
      for (var i = 100; i-- > 0;) {
        final randomInt = getRandomInt(100, 200);
        randomInts.add(randomInt);
        expect(randomInt, greaterThanOrEqualTo(100));
        expect(randomInt, lessThanOrEqualTo(200));
      }

      final areAllTheSame = randomInts.every((value) => value == randomInts[0]);
      expect(areAllTheSame, isFalse);
    });
  });
}
