// Minimal deterministic replacement for `fast-check` used by the fabric.js
// `*.fuzz.spec.ts` ports: generators driven by a seeded PRNG (fixed seed,
// reproducible runs) with a small bias towards boundary values, like
// fast-check does.

import 'dart:math' as math;

/// A value generator (fast-check `Arbitrary`).
class Arbitrary<T> {
  Arbitrary(this.generate);

  final T Function(math.Random r) generate;

  /// fast-check `.map`.
  Arbitrary<R> map<R>(R Function(T value) f) =>
      Arbitrary<R>((r) => f(generate(r)));

  /// fast-check `.filter` (re-draws until accepted).
  Arbitrary<T> filter(bool Function(T value) predicate) => Arbitrary<T>((r) {
        for (var i = 0; i < 10000; i++) {
          final v = generate(r);
          if (predicate(v)) return v;
        }
        throw StateError('filter: no value accepted after 10000 draws');
      });

  /// fast-check `.chain`.
  Arbitrary<R> chain<R>(Arbitrary<R> Function(T value) f) =>
      Arbitrary<R>((r) => f(generate(r)).generate(r));
}

/// fast-check `fc.integer({min, max})` (inclusive bounds).
Arbitrary<int> fcInteger({int min = -0x80000000, int max = 0x7fffffff}) =>
    Arbitrary<int>((r) {
      final roll = r.nextInt(20);
      if (roll == 0) return min;
      if (roll == 1) return max;
      if (roll == 2 && min <= 0 && max >= 0) return 0;
      if (roll < 6) {
        // small values around the lower bound / zero
        final base = (min <= 0 && max >= 0) ? 0 : min;
        final v = base + r.nextInt(21) - 10;
        if (v >= min && v <= max) return v;
      }
      final span = max - min + 1;
      if (span <= 0x100000000) {
        // nextInt supports up to 2^32
        return min +
            (span == 0x100000000
                ? (r.nextInt(0x10000) * 0x10000 + r.nextInt(0x10000))
                : r.nextInt(span));
      }
      return min + (r.nextDouble() * span).floor();
    });

/// fast-check `fc.nat({max})`.
Arbitrary<int> fcNat({int max = 0x7fffffff}) => fcInteger(min: 0, max: max);

/// fast-check `fc.double({min, max, noNaN, noDefaultInfinity})`.
Arbitrary<double> fcDouble({
  double min = -double.maxFinite,
  double max = double.maxFinite,
  bool noNaN = false,
  bool noDefaultInfinity = false,
}) =>
    Arbitrary<double>((r) {
      final roll = r.nextInt(25);
      if (!noNaN && roll == 0) return double.nan;
      if (roll == 1) return min;
      if (roll == 2) return max;
      if (roll == 3 && min <= 0 && max >= 0) return 0;
      if (roll == 4 && min <= -0.0 && max >= -0.0) return -0.0;
      if (roll < 10) {
        // "reasonable" magnitudes, fast-check style
        final mag = math.pow(10, r.nextInt(7) - 3).toDouble();
        final v = (r.nextDouble() * 2 - 1) * mag;
        if (v >= min && v <= max) return v;
      }
      final range = max - min;
      if (range.isFinite) return min + r.nextDouble() * range;
      // huge range: draw sign + exponent
      final e = r.nextInt(600) - 300;
      final v = (r.nextBool() ? 1 : -1) * r.nextDouble() * math.pow(10, e);
      return v.clamp(min, max).toDouble();
    });

/// fast-check `fc.float`-like convenience: finite double in `[min, max]`.
Arbitrary<double> fcFiniteDouble(double min, double max) =>
    fcDouble(min: min, max: max, noNaN: true, noDefaultInfinity: true);

/// fast-check `fc.boolean()`.
Arbitrary<bool> fcBoolean() => Arbitrary<bool>((r) => r.nextBool());

/// fast-check `fc.constantFrom(...values)`.
Arbitrary<T> fcConstantFrom<T>(List<T> values) =>
    Arbitrary<T>((r) => values[r.nextInt(values.length)]);

/// fast-check `fc.constant(value)`.
Arbitrary<T> fcConstant<T>(T value) => Arbitrary<T>((_) => value);

/// fast-check `fc.oneof(...arbs)`.
Arbitrary<T> fcOneOf<T>(List<Arbitrary<T>> arbs) =>
    Arbitrary<T>((r) => arbs[r.nextInt(arbs.length)].generate(r));

/// fast-check `fc.array(arb, {minLength, maxLength})`.
Arbitrary<List<T>> fcArray<T>(Arbitrary<T> arb,
        {int minLength = 0, int maxLength = 10}) =>
    Arbitrary<List<T>>((r) {
      final len = minLength + r.nextInt(maxLength - minLength + 1);
      return [for (var i = 0; i < len; i++) arb.generate(r)];
    });

/// fast-check `fc.string({minLength, maxLength})` over [chars].
Arbitrary<String> fcString(
        {int minLength = 0,
        int maxLength = 10,
        String chars =
            'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 \n\t-_.,;:!?'}) =>
    Arbitrary<String>((r) {
      final len = minLength + r.nextInt(maxLength - minLength + 1);
      final buf = StringBuffer();
      for (var i = 0; i < len; i++) {
        buf.write(chars[r.nextInt(chars.length)]);
      }
      return buf.toString();
    });

/// Default seed of the fuzz ports (fixed, so runs are reproducible).
const int fcDefaultSeed = 20240617;

/// fast-check `fc.assert(fc.property(...), {numRuns})`: runs [body]
/// [numRuns] times with values drawn from a PRNG seeded with [seed].
/// On failure the run index and seed are reported.
void fcAssert(void Function(math.Random r) body,
    {int numRuns = 1000, int seed = fcDefaultSeed}) {
  final r = math.Random(seed);
  for (var run = 0; run < numRuns; run++) {
    try {
      body(r);
    } catch (e) {
      throw StateError('Property failed at run $run (seed $seed): $e');
    }
  }
}

/// Async variant of [fcAssert] (fast-check `fc.asyncProperty`).
Future<void> fcAssertAsync(Future<void> Function(math.Random r) body,
    {int numRuns = 1000, int seed = fcDefaultSeed}) async {
  final r = math.Random(seed);
  for (var run = 0; run < numRuns; run++) {
    try {
      await body(r);
    } catch (e) {
      throw StateError('Property failed at run $run (seed $seed): $e');
    }
  }
}
