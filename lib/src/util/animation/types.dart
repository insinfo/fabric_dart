// Port of fabric.js `src/util/animation/types.ts`.
//
// PORT NOTE: animation options are JS-like maps (as all options in this
// port). Recognised keys (TS `TAnimationOptions`):
// * `startValue` / `endValue`: `num`, `List<num>` or a color (`TColorArg`)
// * `duration` (ms, default 500), `delay` (ms, default 0)
// * `easing`: [TEasingFunction] (array/color animations also accept a
//   function with a 5th `index` argument)
// * `target`: the object the animation is performed on
// * `onStart`: `void Function()`
// * `onChange` / `onComplete`: `(value, valueProgress, durationProgress)`
// * `abort`: `(value, valueProgress, durationProgress) => bool`
// Callbacks are invoked dynamically, so they may declare narrower parameter
// types (e.g. `(double v, double p, double d)` or `(List<double> v, ...)`).

/// `'pending' | 'running' | 'completed' | 'aborted'`
typedef AnimationState = String;

/// Callback called every frame
/// @param {number | number[]} value current value of the animation.
/// @param {number} valueProgress ∈ [0, 1], the current animation progress reflected on value, normalized.
/// 0 is the starting value and 1 is the ending value.
/// @param {number} durationProgress ∈ [0, 1], the current animation duration normalized to 1.
typedef TOnAnimationChangeCallback<T> = void Function(
    T value, double valueProgress, double durationProgress);

/// Called on each step to determine if animation should abort
/// @returns truthy if animation should abort
typedef TAbortCallback<T> = bool Function(
    T value, double valueProgress, double durationProgress);

/// An easing function used to calculate the current value
/// @see (AnimationBase#calculate)
///
/// @param timeElapsed ms elapsed since start
/// @param startValue
/// @param byValue
/// @param duration in ms
/// @returns next value
typedef TEasingFunction = double Function(
    double timeElapsed, double startValue, double byValue, double duration);

/// Easing used by array animations (TS `TEasingFunction<number[]>`): it also
/// receives the index of the animated item.
typedef TArrayEasingFunction = double Function(double timeElapsed,
    double startValue, double byValue, double duration, int index);

/// TS: `ValueAnimationOptions` (`TAnimationOptions<number>`).
typedef ValueAnimationOptions = Map<String, dynamic>;

/// TS: `ArrayAnimationOptions` (`TAnimationOptions<number[]>`).
typedef ArrayAnimationOptions = Map<String, dynamic>;

/// TS: `ColorAnimationOptions`.
typedef ColorAnimationOptions = Map<String, dynamic>;

/// TS: `TAnimationOptions<T>`.
typedef TAnimationOptions = Map<String, dynamic>;

/// TS: `AnimationOptions<T>`.
typedef AnimationOptions = Map<String, dynamic>;
