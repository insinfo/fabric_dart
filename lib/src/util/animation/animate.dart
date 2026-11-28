// Port of fabric.js `src/util/animation/animate.ts`.

import 'animation_base.dart';
import 'array_animation.dart';
import 'color_animation.dart';
import 'types.dart';
import 'value_animation.dart';

export 'animation_base.dart' show AnimationBase;
export 'array_animation.dart' show ArrayAnimation;
export 'color_animation.dart' show ColorAnimation;
export 'value_animation.dart' show ValueAnimation;

/// TS: `TAnimation<T>` (ValueAnimation | ArrayAnimation | ColorAnimation).
typedef TAnimation = AnimationBase;

bool _isArrayAnimation(Map<String, dynamic> options) =>
    options['startValue'] is List || options['endValue'] is List;

/// Changes value(s) from startValue to endValue within a certain period of time,
/// invoking callbacks as the value(s) change.
///
/// @example
/// animate({
///   startValue: 1,
///   endValue: 0,
///   onChange: (v) => {
///     obj.set('opacity', v);
///     // since we are running in a requested frame we should call `renderAll` and not `requestRenderAll`
///     canvas.renderAll();
///   }
/// });
///
/// @example Using lists:
/// animate({
///   startValue: [1, 2, 3],
///   endValue: [2, 4, 6],
///   onChange: ([x, y, zoom]) => {
///     canvas.zoomToPoint(new Point(x, y), zoom);
///     canvas.renderAll();
///   }
/// });
///
/// Returns a [ValueAnimation] or an [ArrayAnimation].
AnimationBase animate([TAnimationOptions? options]) {
  final opts = options ?? <String, dynamic>{};
  final AnimationBase animation =
      _isArrayAnimation(opts) ? ArrayAnimation(opts) : ValueAnimation(opts);
  animation.start();
  return animation;
}

ColorAnimation animateColor([ColorAnimationOptions? options]) {
  final animation = ColorAnimation(options);
  animation.start();
  return animation;
}

/// Alias of [animate] for call sites where a member named `animate` shadows
/// the top-level function (e.g. inside `BaseFabricObject`).
AnimationBase animate$([TAnimationOptions? options]) => animate(options);
