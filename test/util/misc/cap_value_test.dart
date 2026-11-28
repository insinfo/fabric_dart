// Port of fabric.js `src/util/misc/capValue.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/util/misc/cap_value.dart';
import 'package:test/test.dart';

void main() {
  group('capValue', () {
    test('returns uncapped value when within range', () {
      final val = capValue(3, 10, 70);
      expect(val, 10, reason: 'value is not capped');
    });

    test('applies minimum cap when value is too low', () {
      final val = capValue(3, 1, 70);
      expect(val, 3, reason: 'min cap');
    });

    test('applies maximum cap when value is too high', () {
      final val = capValue(3, 80, 70);
      expect(val, 70, reason: 'max cap');
    });
  });
}
