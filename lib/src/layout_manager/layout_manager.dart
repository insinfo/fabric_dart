// Port of fabric.js `src/LayoutManager/LayoutManager.ts`.

// ignore_for_file: constant_identifier_names

import '../constants.dart';
import '../observable.dart';
import '../point.dart';
import '../shapes/group.dart';
import '../shapes/object/fabric_object.dart';
import '../util/misc/matrix.dart';
import '../util/misc/resolve_origin.dart';
import 'constants.dart';
import 'layout_strategies/fit_content_layout.dart';
import 'layout_strategies/layout_strategy.dart';
import 'types.dart';

/// Registry key of [LayoutManager] (TS module constant, exported in Dart).
const String LAYOUT_MANAGER = 'layoutManager';

/// TS: `SerializedLayoutManager = { type: string; strategy: string }`
/// (serialized as a `Map<String, dynamic>` with those keys, see [LayoutManager.toObject]).
typedef SerializedLayoutManager = Map<String, dynamic>;

class LayoutManager {
  LayoutManager([LayoutStrategy? strategy])
      : strategy = strategy ?? FitContentLayout(),
        $subscriptions = Map<FabricObject, List<VoidFunction>>.identity();

  /// PORT NOTE: TS registers this class under [LAYOUT_MANAGER]; it has no
  /// static `type`. Provided for `FabricClassEntry`.
  static const String classType = LAYOUT_MANAGER;

  /// TS: `private _prevLayoutStrategy`
  LayoutStrategy? $prevLayoutStrategy;

  /// TS: `protected _subscriptions`
  Map<FabricObject, List<VoidFunction>> $subscriptions;

  LayoutStrategy strategy;

  void performLayout(LayoutContext context) {
    final strictContext = StrictLayoutContext(
      target: context.target,
      type: context.type,
      strategy: context.strategy ?? strategy,
      prevStrategy: $prevLayoutStrategy,
      bubbles: context.bubbles ?? true,
      path: context.path,
      targets: context.targets,
      x: context.x,
      y: context.y,
      trigger: context.trigger,
      e: context.e,
      overrides: context.overrides,
      deep: context.deep,
    );

    onBeforeLayout(strictContext);

    final layoutResult = getLayoutResult(strictContext);
    if (layoutResult != null) {
      commitLayout(strictContext, layoutResult);
    }

    onAfterLayout(strictContext, layoutResult);
    $prevLayoutStrategy = strictContext.strategy;
  }

  /// Attach handlers for events that we know will invalidate the layout when
  /// performed on child objects ( general transforms ).
  /// Returns the disposers for later unsubscribing and cleanup
  /// @param {FabricObject} object
  /// @param {RegistrationContext & Partial<StrictLayoutContext>} context
  /// @returns {VoidFunction[]} disposers remove the handlers
  List<VoidFunction> attachHandlers(
    FabricObject object,
    RegistrationContext context,
  ) {
    final target = context.target;
    return <String>[
      MODIFIED,
      MOVING,
      RESIZING,
      ROTATING,
      SCALING,
      SKEWING,
      CHANGED,
      MODIFY_POLY,
      MODIFY_PATH,
    ]
        .map((key) => object.on(
              key,
              (e) => performLayout(
                key == MODIFIED
                    ? LayoutContext(
                        type: LAYOUT_TYPE_OBJECT_MODIFIED,
                        trigger: key,
                        e: e,
                        target: target,
                      )
                    : LayoutContext(
                        type: LAYOUT_TYPE_OBJECT_MODIFYING,
                        trigger: key,
                        e: e,
                        target: target,
                      ),
              ),
            ))
        .toList();
  }

  /// Subscribe an object to transform events that will trigger a layout change on the parent
  /// This is important only for interactive groups.
  /// @param object
  /// @param context
  void subscribe(
    FabricObject object,
    RegistrationContext context,
  ) {
    unsubscribe(object, context);
    final disposers = attachHandlers(object, context);
    $subscriptions[object] = disposers;
  }

  /// unsubscribe object layout triggers
  void unsubscribe(
    FabricObject object, [
    RegistrationContext? context,
  ]) {
    for (final d in ($subscriptions[object] ?? <VoidFunction>[])) {
      d();
    }
    $subscriptions.remove(object);
  }

  void unsubscribeTargets(RegistrationContext context) {
    for (final object in context.targets) {
      unsubscribe(object, context);
    }
  }

  void subscribeTargets(RegistrationContext context) {
    for (final object in context.targets) {
      subscribe(object, context);
    }
  }

  void onBeforeLayout(StrictLayoutContext context) {
    final target = context.target, type = context.type;
    final canvas = target.canvas;
    // handle layout triggers subscription
    // @TODO: gate the registration when the group is interactive
    if (type == LAYOUT_TYPE_INITIALIZATION || type == LAYOUT_TYPE_ADDED) {
      subscribeTargets(context);
    } else if (type == LAYOUT_TYPE_REMOVED) {
      unsubscribeTargets(context);
    }
    // fire layout event (event will fire only for layouts after initialization layout)
    target.fire('layout:before', <String, dynamic>{
      'context': context,
    });
    if (canvas != null) {
      canvas.fire('object:layout:before', <String, dynamic>{
        'target': target,
        'context': context,
      });
    }

    if (type == LAYOUT_TYPE_IMPERATIVE && context.deep == true) {
      // traverse the tree
      target.forEachObject((object, index, array) {
        if (object is Group) {
          object.layoutManager.performLayout(
            context.copy(target: object, bubbles: false, keepStrategy: false),
          );
        }
      });
    }
  }

  LayoutResult? getLayoutResult(StrictLayoutContext context) {
    final target = context.target,
        strategy = context.strategy,
        type = context.type;

    final result = strategy.calcLayoutResult(context, target.getObjects());

    if (result == null) {
      return null;
    }

    final prevCenter = type == LAYOUT_TYPE_INITIALIZATION
        ? Point()
        : target.getRelativeCenterPoint();

    final nextCenter = result.center,
        correction = result.correction ?? Point(),
        relativeCorrection = result.relativeCorrection ?? Point();
    final offset = prevCenter
        .subtract(nextCenter)
        .add(correction)
        .transform(
          // in `initialization` we do not account for target's transformation matrix
          type == LAYOUT_TYPE_INITIALIZATION
              ? iMatrix
              : invertTransform(target.calcOwnMatrix()),
          true,
        )
        .add(relativeCorrection);

    return LayoutResult(
      result: result,
      prevCenter: prevCenter,
      nextCenter: nextCenter,
      offset: offset,
    );
  }

  void commitLayout(
    StrictLayoutContext context,
    LayoutResult layoutResult,
  ) {
    final target = context.target;
    final size = layoutResult.result!.size,
        nextCenter = layoutResult.nextCenter;
    // set dimensions
    target.set(<String, dynamic>{'width': size.x, 'height': size.y});
    // layout descendants
    layoutObjects(context, layoutResult);
    //  set position
    // in `initialization` we do not account for target's transformation matrix
    if (context.type == LAYOUT_TYPE_INITIALIZATION) {
      // TODO: what about strokeWidth?
      target.set(<String, dynamic>{
        'left':
            context.x ?? nextCenter.x + size.x * resolveOrigin(target.originX),
        'top':
            context.y ?? nextCenter.y + size.y * resolveOrigin(target.originY),
      });
    } else {
      target.setPositionByOrigin(nextCenter, CENTER, CENTER);
      // invalidate
      target.setCoords();
      target.set('dirty', true);
    }
  }

  void layoutObjects(
    StrictLayoutContext context,
    LayoutResult layoutResult,
  ) {
    final target = context.target;
    //  adjust objects to account for new center
    target.forEachObject((object, index, array) {
      if (identical(object.group, target)) {
        layoutObject(context, layoutResult, object);
      }
    });
    // adjust clip path to account for new center
    if (context.strategy.shouldLayoutClipPath(context)) {
      layoutObject(context, layoutResult, target.clipPath as FabricObject);
    }
  }

  /// @param {FabricObject} object
  /// @param {Point} offset
  void layoutObject(
    StrictLayoutContext context,
    LayoutResult layoutResult,
    FabricObject object,
  ) {
    final offset = layoutResult.offset;
    // TODO: this is here for cache invalidation.
    // verify if this is necessary since we have explicit
    // cache invalidation at the end of commitLayout
    object.set(<String, dynamic>{
      'left': object.left + offset.x,
      'top': object.top + offset.y,
    });
  }

  void onAfterLayout(
    StrictLayoutContext context, [
    LayoutResult? layoutResult,
  ]) {
    final target = context.target, bubbles = context.bubbles;
    final bubblingContext =
        context.copy(keepStrategy: false, keepBubbles: false);
    final canvas = target.canvas;

    //  fire layout event (event will fire only for layouts after initialization layout)
    target.fire('layout:after', <String, dynamic>{
      'context': context,
      'result': layoutResult,
    });
    if (canvas != null) {
      canvas.fire('object:layout:after', <String, dynamic>{
        'context': context,
        'result': layoutResult,
        'target': target,
      });
    }

    //  bubble
    final parent = target.parent;
    if (bubbles && parent != null) {
      //  add target to context#path
      (bubblingContext.path ??= <Group>[]).add(target);
      //  all parents should invalidate their layout
      parent.layoutManager.performLayout(bubblingContext.copy(target: parent));
    }
    target.set('dirty', true);
  }

  void dispose() {
    final subscriptions = $subscriptions;
    for (final disposers in subscriptions.values) {
      for (final d in disposers) {
        d();
      }
    }
    subscriptions.clear();
  }

  SerializedLayoutManager toObject() {
    return <String, dynamic>{
      'type': LAYOUT_MANAGER,
      'strategy': strategy.constructorType,
    };
  }

  SerializedLayoutManager toJSON() {
    return toObject();
  }
}
