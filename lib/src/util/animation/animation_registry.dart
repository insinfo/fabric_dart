// Port of fabric.js `src/util/animation/AnimationRegistry.ts`.

import 'dart:collection';

import 'animation_base.dart';

/// TS: `Pick<AnimationBase, keyof AnimationBase>`
typedef AnimationContext = AnimationBase;

/// Array holding all running animations
class AnimationRegistry with ListMixin<AnimationContext> {
  final List<AnimationContext> _items = <AnimationContext>[];

  @override
  int get length => _items.length;

  @override
  set length(int value) => _items.length = value;

  @override
  AnimationContext operator [](int index) => _items[index];

  @override
  void operator []=(int index, AnimationContext value) => _items[index] = value;

  @override
  void add(AnimationContext element) => _items.add(element);

  /// TS: `push`
  void push(AnimationContext context) => _items.add(context);

  /// Remove a single animation using an animation context
  /// @param {AnimationContext} context
  @override
  bool remove(Object? context) {
    final index = _items.indexOf(context as AnimationContext);
    if (index > -1) {
      _items.removeAt(index);
      return true;
    }
    return false;
  }

  /// Cancel all running animations on the next frame
  List<AnimationContext> cancelAll() {
    final animations = List<AnimationContext>.of(_items);
    _items.clear();
    for (final animation in animations) {
      animation.abort();
    }
    return animations;
  }

  /// Cancel all running animations attached to a canvas on the next frame
  /// @param {StaticCanvas} [canvas]
  List<AnimationContext> cancelByCanvas([Object? canvas]) {
    if (canvas == null) {
      return [];
    }
    final animations = _items.where((animation) {
      final target = animation.target;
      if (identical(target, canvas)) return true;
      if (target == null) return false;
      // PORT NOTE: a JS object literal target (`{ canvas }`) is a Map here.
      if (target is Map) return identical(target['canvas'], canvas);
      try {
        return identical((target as dynamic).canvas, canvas);
      } on NoSuchMethodError {
        return false;
      }
    }).toList();
    for (final animation in animations) {
      animation.abort();
    }
    return animations;
  }

  /// Cancel all running animations for target on the next frame
  /// @param [target]
  List<AnimationContext> cancelByTarget([Object? target]) {
    if (target == null) {
      return [];
    }
    final animations = _items
        .where((animation) => identical(animation.target, target))
        .toList();
    for (final animation in animations) {
      animation.abort();
    }
    return animations;
  }
}

final AnimationRegistry runningAnimations = AnimationRegistry();
