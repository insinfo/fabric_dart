// Dart-only test (`resolveOrigin.ts` has no TS spec). Moved from the former
// aggregated `test/util/misc/misc_test.dart`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/util/misc/resolve_origin.dart';
import 'package:test/test.dart';

void main() {
  group('resolveOrigin (port extra)', () {
    test('resolves string and numeric origins', () {
      expect(resolveOrigin('left'), -0.5);
      expect(resolveOrigin('center'), 0);
      expect(resolveOrigin('bottom'), 0.5);
      expect(resolveOrigin(0.75), 0.25);
    });
  });
}
