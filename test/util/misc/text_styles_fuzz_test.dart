// Port of fabric.js `src/util/misc/textStyles.fuzz.spec.ts` (fast-check →
// seeded generators, see `test/support/fast_check.dart`).
@TestOn('browser')
library;

import 'dart:convert';

import 'package:fabric_dart/src/shapes/text/styled_text.dart';
import 'package:fabric_dart/src/util/lang_string.dart';
import 'package:fabric_dart/src/util/misc/text_styles.dart';
import 'package:test/test.dart';

import '../../support/fast_check.dart';

final grapheme = fcConstantFrom(['a', ' ', 'é', 'é', '🙂', '👩🏽‍💻', '🇮🇹']);
final line = fcArray(grapheme, maxLength: 12).map((chars) => chars.join(''));

/// fast-check `fc.record({...}, { requiredKeys: [] })`: every key optional.
final Map<String, Arbitrary<Object>> _styleFields = {
  'fill': fcConstantFrom(['red', 'blue', '#000000']),
  'stroke': fcConstantFrom(['green', '#ffffff']),
  'strokeWidth': fcInteger(min: 0, max: 5),
  'fontSize': fcInteger(min: 1, max: 100),
  'fontWeight': fcConstantFrom(['normal', 'bold']),
  'fontStyle': fcConstantFrom(['normal', 'italic']),
  'fontFamily': fcConstantFrom(['serif', 'sans-serif', 'monospace']),
  'textBackgroundColor': fcConstantFrom(['red', 'blue']),
  'textDecorationColor': fcConstantFrom(['red', 'blue']),
  'textDecorationThickness': fcInteger(min: 0, max: 100),
  'underline': fcBoolean(),
  'overline': fcBoolean(),
  'linethrough': fcBoolean(),
  'deltaY': fcInteger(min: -10, max: 10),
};
final style = Arbitrary<TextStyleDeclaration>((r) {
  final declaration = <String, dynamic>{};
  _styleFields.forEach((key, arb) {
    if (r.nextBool()) declaration[key] = arb.generate(r);
  });
  return declaration;
});

/// fast-check `fc.option(style, { nil: undefined })` (nil ~1/6 of the time).
final optionStyle = Arbitrary<TextStyleDeclaration?>(
    (r) => r.nextInt(6) == 0 ? null : style.generate(r));

typedef TextCase = ({List<String> lines, TextStyle styles});

final textCase = fcArray(line, minLength: 1, maxLength: 6).chain((lines) {
  final characters = lines.map(graphemeSplit).toList();
  final length = characters.fold<int>(0, (sum, chars) => sum + chars.length);
  return fcArray(optionStyle, minLength: length, maxLength: length)
      .map<TextCase>((declarations) {
    final TextStyle styles = {};
    var index = 0;
    for (var lineIndex = 0; lineIndex < characters.length; lineIndex++) {
      final chars = characters[lineIndex];
      for (var charIndex = 0; charIndex < chars.length; charIndex++) {
        final declaration = declarations[index++];
        if (declaration != null && declaration.isNotEmpty) {
          styles[lineIndex] ??= {};
          styles[lineIndex]![charIndex] = declaration;
        }
      }
    }
    return (lines: lines, styles: styles);
  });
});
const numRuns = 1000;

/// `structuredClone` of a TextStyle.
TextStyle cloneTextStyle(TextStyle styles) => {
      for (final l in styles.entries)
        l.key: {
          for (final c in l.value.entries)
            c.key: Map<String, dynamic>.of(c.value),
        },
    };

/// `structuredClone` of a style ranges array.
TextStyleArray cloneRanges(TextStyleArray ranges) => [
      for (final r in ranges)
        {
          ...r,
          'style': Map<String, dynamic>.of(r['style'] as Map<String, dynamic>),
        },
    ];

void main() {
  group('Text style property tests', () {
    for (final newline in ['\n', '\r\n']) {
      test(
          'preserves sparse per-grapheme styles with ${jsonEncode(newline)} line endings',
          () {
        void property(TextCase c) {
          final text = c.lines.join(newline);
          final ranges = stylesToArray(c.styles, text);
          final restored = stylesFromArray(ranges, text);
          expect(restored, c.styles);
          expect(stylesToArray(restored, text), ranges);
        }

        // fast-check `examples`
        property((
          lines: ['', 'a'],
          styles: {
            1: {
              0: {'deltaY': 0},
            },
          },
        ));
        fcAssert((r) => property(textCase.generate(r)), numRuns: numRuns);
      });
    }

    test('serialization and restored style edits do not mutate inputs', () {
      fcAssert((r) {
        final c = textCase.generate(r);
        final text = c.lines.join('\n');
        final original = cloneTextStyle(c.styles);
        final ranges = stylesToArray(c.styles, text);
        final originalRanges = cloneRanges(ranges);
        final restored = stylesFromArray(ranges, text);
        for (final line in restored.values) {
          for (final style in line.values) {
            style['fontSize'] = 9999;
          }
        }
        expect(c.styles, original);
        expect(ranges, originalRanges);
      }, numRuns: numRuns);
    });

    // Extra (port phase) case kept from the former aggregated
    // `test/util/misc/misc_test.dart`.
    test('stylesToArray / stylesFromArray roundtrip (port extra)', () {
      const text = 'abc\ndef';
      final TextStyle styles = {
        0: {
          0: <String, dynamic>{'fill': 'red'},
          1: <String, dynamic>{'fill': 'red'},
          2: <String, dynamic>{'fill': 'blue'},
        },
        1: {
          1: <String, dynamic>{'fontSize': 20},
        },
      };
      final ranges = stylesToArray(styles, text);
      expect(ranges, [
        {
          'start': 0,
          'end': 2,
          'style': {'fill': 'red'},
        },
        {
          'start': 2,
          'end': 3,
          'style': {'fill': 'blue'},
        },
        {
          'start': 4,
          'end': 5,
          'style': {'fontSize': 20},
        },
      ]);
      expect(stylesFromArray(ranges, text), styles);
      // JSON-like object form
      expect(
          stylesFromArray({
            '0': {
              '1': {'fill': 'red'},
            },
          }, text),
          {
            0: {
              1: {'fill': 'red'},
            },
          });
    });
  });
}
