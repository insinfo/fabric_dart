// Port of fabric.js `src/util/internals/cloneStyles.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/shapes/text/styled_text.dart';
import 'package:fabric_dart/src/util/internals/clone_styles.dart';
import 'package:test/test.dart';

void main() {
  group('cloneStyles', () {
    test('clones a styles object deeply', () {
      final CompleteTextStyleDeclaration style = {
        'fill': 'blue',
        'stroke': 'red',
        'strokeWidth': 8,
        'fontSize': 44,
        'fontFamily': 'Roboto',
        'fontWeight': 'bold',
        'fontStyle': 'italic',
        'textBackgroundColor': 'green',
        'deltaY': -5,
        'overline': true,
        'underline': false,
        'linethrough': true,
        'textDecorationThickness': 66.667,
      };

      final TextStyle testObject = {
        0: {0: style, 6: style},
        1: {0: style, 3: style},
        2: {0: style, 3: style},
      };
      final cloned = cloneStyles(testObject);
      expect(cloned, testObject);
      expect(identical(cloned, testObject), isFalse);
      expect(cloned[0], testObject[0]);
      expect(identical(cloned[0], testObject[0]), isFalse);
      expect(cloned[2]![3], testObject[2]![3]);
      expect(identical(cloned[2]![3], testObject[2]![3]), isFalse);
    });
  });
}
