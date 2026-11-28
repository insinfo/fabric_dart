// Port of fabric.js `src/LayoutManager/types.ts`.
//
// PORT NOTES:
// * The TS union `LayoutContext` (`InitializationLayoutContext |
//   CollectionChangeLayoutContext | ObjectModifiedLayoutContext |
//   ObjectModifyingLayoutContext | ImperativeLayoutContext`) is a single Dart
//   class [LayoutContext] whose variant-specific keys are nullable fields
//   (`targets`, `x`, `y`, `trigger`, `e`, `overrides`, `bubbles`, `deep`).
//   The variant aliases are kept as `typedef`s for documentation.
// * [StrictLayoutContext] extends [LayoutContext] narrowing `strategy`
//   (non null) and `bubbles` (non null) and adding `prevStrategy` and
//   `stopPropagation()`.
// * Object spreads (`{...context, target}`) are implemented by [LayoutContext.copy].

import '../point.dart';
import '../shapes/group.dart';
import '../shapes/object/fabric_object.dart';
import 'layout_strategies/layout_strategy.dart';

/// TS: `typeof LAYOUT_TYPE_INITIALIZATION | LAYOUT_TYPE_OBJECT_MODIFYING |
/// LAYOUT_TYPE_OBJECT_MODIFIED | LAYOUT_TYPE_ADDED | LAYOUT_TYPE_REMOVED |
/// LAYOUT_TYPE_IMPERATIVE`
typedef LayoutTrigger = String;

class LayoutStrategyResult {
  LayoutStrategyResult({
    required this.center,
    this.correction,
    this.relativeCorrection,
    required this.size,
  });

  /// new center point as measured by the **containing** plane (same as `left` with `originX` set to `center`)
  Point center;

  /// correction vector to translate objects by, measured in the same plane as `center`
  ///
  /// Since objects are measured relative to the group's center, once the group's size changes we must apply a correction to
  /// the objects' positions so that they relate to the new center.
  /// In other words, this value makes it possible to layout objects relative to the tl corner, for instance, but not only.
  Point? correction;

  /// correction vector to translate objects by as measured by the plane
  Point? relativeCorrection;

  /// new width and height of the layout target
  Point size;

  @override
  String toString() =>
      'LayoutStrategyResult(center: $center, correction: $correction, '
      'relativeCorrection: $relativeCorrection, size: $size)';
}

class LayoutResult {
  LayoutResult({
    this.result,
    required this.prevCenter,
    required this.nextCenter,
    required this.offset,
  });

  LayoutStrategyResult? result;
  Point prevCenter;
  Point nextCenter;

  /// The vector used to offset objects by, as measured by the plane
  Point offset;
}

/// TS: `ImperativeLayoutCommonOptions & { strategy?: LayoutStrategy }`
class ImperativeLayoutOptions {
  ImperativeLayoutOptions({
    this.overrides,
    this.bubbles,
    this.deep,
    this.strategy,
  });

  LayoutStrategyResult? overrides;
  bool? bubbles;
  bool? deep;
  LayoutStrategy? strategy;
}

/// TS: `RegistrationContext = { targets: FabricObject[]; target: Group }`
class RegistrationContext {
  RegistrationContext({required this.target, List<FabricObject>? targets})
      : targets = targets ?? <FabricObject>[];

  Group target;
  List<FabricObject> targets;
}

/// TS: `LayoutContext` (union of all the layout context variants).
class LayoutContext extends RegistrationContext {
  LayoutContext({
    required super.target,
    required this.type,
    this.strategy,
    this.path,
    super.targets,
    this.x,
    this.y,
    this.trigger,
    this.e,
    this.overrides,
    this.bubbles,
    this.deep,
  });

  LayoutStrategy? strategy;

  LayoutTrigger type;

  /// array of objects starting from the object that triggered the call to the current one
  List<Group>? path;

  /// `InitializationLayoutContext.x`
  double? x;

  /// `InitializationLayoutContext.y`
  double? y;

  /// `ObjectModified/ModifyingLayoutContext.trigger`
  String? trigger;

  /// `ObjectModified/ModifyingLayoutContext.e` (the event payload).
  Object? e;

  /// `ImperativeLayoutContext.overrides`
  LayoutStrategyResult? overrides;

  /// `ImperativeLayoutContext.bubbles`
  bool? bubbles;

  /// `ImperativeLayoutContext.deep`
  bool? deep;

  /// TS spread `{ ...context }` (shallow copy). `path` list is shared like in JS.
  /// [keepStrategy] / [keepBubbles] set to `false` emulate the TS rest
  /// destructuring that omits those keys (`const { strategy: _, ...rest } = context`).
  LayoutContext copy({
    Group? target,
    bool? bubbles,
    bool keepStrategy = true,
    bool keepBubbles = true,
  }) =>
      LayoutContext(
        target: target ?? this.target,
        type: type,
        strategy: keepStrategy ? strategy : null,
        path: path,
        targets: targets,
        x: x,
        y: y,
        trigger: trigger,
        e: e,
        overrides: overrides,
        bubbles: bubbles ?? (keepBubbles ? this.bubbles : null),
        deep: deep,
      );
}

typedef CommonLayoutContext = LayoutContext;
typedef InitializationLayoutContext = LayoutContext;
typedef CollectionChangeLayoutContext = LayoutContext;
typedef ObjectModifiedLayoutContext = LayoutContext;
typedef ObjectModifyingLayoutContext = LayoutContext;
typedef ImperativeLayoutContext = LayoutContext;

/// TS: `LayoutContext & { strategy: LayoutStrategy; prevStrategy?:
/// LayoutStrategy; bubbles: boolean; stopPropagation(): void }`
class StrictLayoutContext extends LayoutContext {
  StrictLayoutContext({
    required super.target,
    required super.type,
    required LayoutStrategy strategy,
    this.prevStrategy,
    bool bubbles = true,
    super.path,
    super.targets,
    super.x,
    super.y,
    super.trigger,
    super.e,
    super.overrides,
    super.deep,
  }) : super(strategy: strategy, bubbles: bubbles);

  LayoutStrategy? prevStrategy;

  @override
  LayoutStrategy get strategy => super.strategy!;

  @override
  bool get bubbles => super.bubbles ?? true;

  void stopPropagation() {
    bubbles = false;
  }
}

/// TS: `LayoutBeforeEvent = { context: StrictLayoutContext }` (event payload map).
typedef LayoutBeforeEvent = Map<String, dynamic>;

/// TS: `LayoutAfterEvent = { context: StrictLayoutContext; result?: LayoutResult }`
/// (event payload map). `result` will be undefined if layout was skipped.
typedef LayoutAfterEvent = Map<String, dynamic>;
