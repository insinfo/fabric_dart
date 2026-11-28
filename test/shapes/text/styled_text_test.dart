// Port of fabric.js `src/shapes/Text/StyledText.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/shapes/text/text.dart';
import 'package:fabric_dart/src/util/lang_string.dart';
import 'package:test/test.dart';

void main() {
  group('setSelectionStyles', () {
    test('will set properties at the correct position', () {
      final text = FabricText('Hello', {
        'styles': {
          0: {
            0: {'fontSize': 33, 'fill': 'blue', 'deltaY': 44},
          },
        },
      });
      final styles = text.getSelectionStyles(0, 2);
      final style1 = styles[0], style2 = styles[1];
      expect(style1['fontSize'], 33);
      expect(style1['deltaY'], 44);
      expect(style1['fill'], 'blue');
      expect(style2, equals({}));
      text.setSelectionStyles({'fontSize': null, 'deltaY': 0}, 0, 2);
      final after = text.getSelectionStyles(0, 2);
      final style1After = after[0], style2After = after[1];
      expect(style1After.containsKey('fontSize'), isFalse);
      expect(style1After['deltaY'], 0);
      expect(style1After['fill'], 'blue');
      expect(style2After, equals({'deltaY': 0}));
    });
  });

  group('toObject', () {
    test('Will serialize text with graphemes in mind', () {
      final text = FabricText('🤩🤩\nHello', {
        'styles': {
          1: {
            0: {'fontSize': 40},
          },
        },
      });
      final serializedStyles = text.toObject()['styles'] as List;
      expect(
          serializedStyles,
          equals([
            {
              'start': 2,
              'end': 3,
              'style': {'fontSize': 40},
            },
          ]));
      expect((serializedStyles[0] as Map)['start'],
          graphemeSplit(text.textLines[0]).length);
    });
  });
}
