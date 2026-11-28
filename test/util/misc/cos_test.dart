// Port of fabric.js `src/util/misc/cos.spec.ts`.
@TestOn('browser')
library;

import 'dart:math' as math;

import 'package:fabric_dart/src/util/misc/cos.dart';
import 'package:fabric_dart/src/util/misc/sin.dart';
import 'package:test/test.dart';

void main() {
  group('cos', () {
    test('calculates cosine values correctly', () {
      expect(cos(0), 1, reason: 'cos 0 correct');
      expect(cos(math.pi / 2), 0, reason: 'cos 90 correct');
      expect(cos(math.pi), -1, reason: 'cos 180 correct');
      expect(cos((3 * math.pi) / 2), 0, reason: 'cos 270 correct');
    });
  });

  // Extra (port phase): `sin.ts` has no spec of its own.
  group('sin (port extra)', () {
    test('calculates sine values correctly', () {
      expect(sin(0), 0);
      expect(sin(math.pi / 2), 1);
      expect(sin(math.pi), 0);
      expect(sin(3 * math.pi / 2), -1);
      expect(sin(-math.pi / 2), -1);
    });
  });
}
