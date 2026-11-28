// Port of fabric.js `src/color/Color.fuzz.spec.ts` (fast-check → seeded
// generators, see `test/support/fast_check.dart`).
@TestOn('browser')
library;

import 'package:fabric_dart/src/color/color.dart';
import 'package:fabric_dart/src/util/internals/js_compat.dart';
import 'package:test/test.dart';

import '../support/fast_check.dart';

final byte = fcOneOf<int>([
  fcConstantFrom([0, 1, 254, 255]),
  fcInteger(min: 0, max: 255),
]);
final rgb = Arbitrary<List<int>>(
    (r) => [byte.generate(r), byte.generate(r), byte.generate(r)]);
final alpha = fcInteger(min: 0, max: 1024).map((n) => n / 1024);
final nibble = fcInteger(min: 0, max: 15);
const numRuns = 1000;

/// JS template-literal interpolation of a number.
String n(num v) => jsNumberToString(v);

void main() {
  group('Color property tests', () {
    test('preserves RGB channels through hex serialization and parsing', () {
      fcAssert((r) {
        final channels = rgb.generate(r);
        final color = Color(channels);
        expect(Color('#${color.toHex()}').getSource(), [...channels, 1]);
        expect(Color(color.toRgb()).getSource(), [...channels, 1]);
      }, numRuns: numRuns);
    });

    test('preserves RGBA with only the expected hex alpha quantization', () {
      fcAssert((r) {
        final channels = rgb.generate(r), a = alpha.generate(r);
        final color = Color([...channels, a]);
        final restored = Color('#${color.toHexa()}');
        expect(restored.getSource().sublist(0, 3), channels);
        expect((restored.getAlpha() - a).abs(),
            lessThanOrEqualTo(1 / 510 + 1e-12));
        expect(Color(color.toRgba()).getSource(), [...channels, a]);
      }, numRuns: numRuns);
    });

    test('expands short hex colors with optional alpha, prefix, and mixed case',
        () {
      final letterCases = fcConstantFrom(['lower', 'upper', 'mixed']);
      fcAssert((rnd) {
        final r = nibble.generate(rnd),
            g = nibble.generate(rnd),
            b = nibble.generate(rnd),
            a = nibble.generate(rnd);
        final withAlpha = rnd.nextBool(), withPrefix = rnd.nextBool();
        final letterCase = letterCases.generate(rnd);
        final digits = [r, g, b, if (withAlpha) a];
        final hex = [
          for (var index = 0; index < digits.length; index++)
            (letterCase == 'upper' || (letterCase == 'mixed' && index % 2 == 0))
                ? digits[index].toRadixString(16).toUpperCase()
                : digits[index].toRadixString(16),
        ].join('');
        final color = Color((withPrefix ? '#' : '') + hex);
        expect(color.getSource().sublist(0, 3), [r * 17, g * 17, b * 17]);
        // vitest toBeCloseTo(v, 12)
        expect(color.getAlpha(), closeTo(withAlpha ? a / 15 : 1, 0.5e-12));
      }, numRuns: numRuns);
    });

    test('comma and whitespace RGB syntax agree, including percentage alpha',
        () {
      final percents = fcInteger(min: 0, max: 100);
      fcAssert((rnd) {
        final [r, g, b] = rgb.generate(rnd);
        final percent = percents.generate(rnd);
        final expected = [r, g, b, percent / 100];
        expect(Color('rgba($r, $g, $b, $percent%)').getSource(), expected);
        expect(Color('rgb(\t$r\n$g  $b / $percent% )').getSource(), expected);
      }, numRuns: numRuns);
    });

    test(
        'HSL hue wraps after a full turn, including negative hues and grey colors',
        () {
      final hues = fcInteger(min: -360, max: 360);
      final percents = fcInteger(min: 0, max: 100);
      fcAssert((rnd) {
        final hue = hues.generate(rnd),
            saturation = percents.generate(rnd),
            lightness = percents.generate(rnd);
        final source =
            Color('hsl(${n(hue)}deg $saturation% $lightness%)').getSource();
        expect(
            Color('hsl(${n(hue + 360)}deg $saturation% $lightness%)')
                .getSource(),
            source);
        expect(source.every((v) => v.isFinite), true);
      }, numRuns: numRuns);
    });
  });
}
