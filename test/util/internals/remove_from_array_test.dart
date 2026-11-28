// Port of fabric.js `src/util/internals/removeFromArray.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/util/internals/remove_from_array.dart';
import 'package:test/test.dart';

void main() {
  group('removeFromArray', () {
    test('removes elements from arrays correctly', () {
      var testArray = <Object>[1, 2, 3, 4, 5];

      removeFromArray(testArray, 2);
      expect(testArray, [1, 3, 4, 5]);
      expect(identical(removeFromArray(testArray, 1), testArray), isTrue);

      testArray = <Object>[1, 2, 3, 1];
      removeFromArray(testArray, 1);
      expect(testArray, [2, 3, 1]);

      testArray = <Object>[1, 2, 3];
      removeFromArray(testArray, 12);
      expect(testArray, [1, 2, 3]);

      testArray = <Object>[];
      removeFromArray(testArray, 1);
      expect(testArray, <Object>[]);

      testArray = <Object>['0'];
      removeFromArray(testArray, 0);
      expect(testArray, ['0']);
    });
  });
}
