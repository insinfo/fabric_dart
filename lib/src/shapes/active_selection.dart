// Port of fabric.js `src/shapes/ActiveSelection.ts`.

import 'package:web/web.dart' as web;

import '../controls/control_rendering.dart';
import '../layout_manager/active_selection_layout_manager.dart';
import '../layout_manager/constants.dart';
import '../layout_manager/layout_manager.dart';
import '../observable.dart';
import '../util/internals/console.dart';
import 'group.dart';
import 'object/fabric_object.dart';

/// TS: `'canvas-stacking' | 'selection-order'`
typedef MultiSelectionStacking = String;

/// TS: `ActiveSelectionOptions` (options map).
typedef ActiveSelectionOptions = Map<String, dynamic>;

final Map<String, dynamic> activeSelectionDefaultValues = <String, dynamic>{
  'multiSelectionStacking': 'canvas-stacking',
};

/// Used by Canvas to manage selection.
///
/// @example
/// class MyActiveSelection extends ActiveSelection {
///   ...
/// }
///
/// // override the default `ActiveSelection` class
/// classRegistry.setClass(MyActiveSelection)
class ActiveSelection extends Group {
  ActiveSelection([List<FabricObject>? objects, Map<String, dynamic>? options])
      : super() {
    options ??= <String, dynamic>{};
    assign(ActiveSelection.ownDefaults);
    setOptions(options);
    final left = options['left'],
        top = options['top'],
        layoutManager = options['layoutManager'] as LayoutManager?;
    groupInit(objects ?? <FabricObject>[], <String, dynamic>{
      'left': left,
      'top': top,
      'layoutManager': layoutManager ?? ActiveSelectionLayoutManager(),
    });
  }

  static const String classType = 'ActiveSelection';

  @override
  String get constructorType => classType;

  static Map<String, dynamic> ownDefaults = activeSelectionDefaultValues;

  static Map<String, dynamic> getDefaults() => <String, dynamic>{
        ...Group.getDefaults(),
        ...ActiveSelection.ownDefaults,
      };

  @override
  Map<String, dynamic> constructorGetDefaults() =>
      ActiveSelection.getDefaults();

  /// controls how selected objects are added during a multiselection event
  /// - `canvas-stacking` adds the selected object to the active selection while respecting canvas object stacking order
  /// - `selection-order` adds the selected object to the top of the stack,
  /// meaning that the stack is ordered by the order in which objects were selected
  /// @default `canvas-stacking`
  MultiSelectionStacking multiSelectionStacking = 'canvas-stacking';

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'multiSelectionStacking':
        return multiSelectionStacking;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'multiSelectionStacking':
        multiSelectionStacking = (value ?? 'canvas-stacking') as String;
        break;
      default:
        super.setProperty(key, value);
    }
  }

  @override
  bool hasProperty(String key) =>
      key == 'multiSelectionStacking' || super.hasProperty(key);

  /// @private
  @override
  bool $shouldSetNestedCoords() {
    return true;
  }

  /// @private
  /// @override we don't want the selection monitor to be active
  @override
  void $$objectSelectionMonitor(bool selected, FabricEvent ev) {
    //  noop
  }

  /// Adds objects with respect to {@link multiSelectionStacking}
  /// @param targets object to add to selection
  void multiSelectAdd(List<FabricObject> targets) {
    if (multiSelectionStacking == 'selection-order') {
      add(targets);
    } else {
      //  respect object stacking as it is on canvas
      //  perf enhancement for large ActiveSelection: consider a binary search of `isInFrontOf`
      for (final target in targets) {
        final index =
            $objects.indexWhere((obj) => obj.isInFrontOf(target) == true);
        final insertAt = index == -1
            ? //  `target` is in front of all other objects
            size()
            : index;
        this.insertAt(insertAt, <FabricObject>[target]);
      }
    }
  }

  /// @override block ancestors/descendants of selected objects from being selected to prevent a circular object tree
  @override
  bool canEnterGroup(FabricObject object) {
    if (getObjects().any(
      (o) => o.isDescendantOf(object) || object.isDescendantOf(o),
    )) {
      //  prevent circular object tree
      log(
        'error',
        'ActiveSelection: circular object trees are not supported, this call has no effect',
      );
      return false;
    }

    return super.canEnterGroup(object);
  }

  /// Change an object so that it can be part of an active selection.
  /// this method is called by multiselectAdd from canvas code.
  /// @private
  /// @param {FabricObject} object
  /// @param {boolean} [removeParentTransform] true if object is in canvas coordinate plane
  @override
  void enterGroup(FabricObject object, [bool? removeParentTransform]) {
    // This condition check that the object has currently a group, and the group
    // is also its parent, meaning that is not in an active selection, but is
    // in a normal group.
    if (object.parent != null && identical(object.parent, object.group)) {
      // Disconnect the object from the group functionalities, but keep the ref parent intact
      // for later re-enter
      object.parent!.$exitGroup(object);
      // in this case the object is probably inside an active selection.
    } else if (object.group != null &&
        !identical(object.parent, object.group)) {
      // in this case group.remove will also clear the old parent reference.
      object.group!.remove(<FabricObject>[object]);
    }
    // enter the active selection from a render perspective
    // the object will be in the objects array of both the ActiveSelection and the Group
    // but referenced in the group's _activeObjects so that it won't be rendered twice.
    $enterGroup(object, removeParentTransform);
  }

  /// we want objects to retain their canvas ref when exiting instance
  /// @private
  /// @param {FabricObject} object
  /// @param {boolean} [removeParentTransform] true if object should exit group without applying group's transform to it
  @override
  void exitGroup(FabricObject object, [bool? removeParentTransform]) {
    $exitGroup(object, removeParentTransform);
    // return to parent
    object.parent?.$enterGroup(object, true);
  }

  /// @private
  /// @param {'added'|'removed'} type
  /// @param {FabricObject[]} targets
  @override
  void $onAfterObjectsChange(String type, List<FabricObject> targets) {
    super.$onAfterObjectsChange(type, targets);
    final groups = Set<Group>.identity();
    for (final object in targets) {
      final parent = object.parent;
      if (parent != null) groups.add(parent);
    }
    if (type == LAYOUT_TYPE_REMOVED) {
      //  invalidate groups' layout and mark as dirty
      for (final group in groups) {
        group.$onAfterObjectsChange(LAYOUT_TYPE_ADDED, targets);
      }
    } else {
      //  mark groups as dirty
      for (final group in groups) {
        group.$set('dirty', true);
      }
    }
  }

  /// @override remove all objects
  @override
  bool onDeselect([Map<String, dynamic>? options]) {
    removeAll();
    return false;
  }

  /// Returns string representation of a group
  /// @return {String}
  @override
  String toString() {
    return '#<ActiveSelection: (${complexity()})>';
  }

  /// Decide if the object should cache or not. The Active selection never caches
  /// @return {Boolean}
  @override
  bool shouldCache() {
    return false;
  }

  /// Check if this group or its parent group are caching, recursively up
  /// @return {Boolean}
  @override
  bool isOnACache() {
    return false;
  }

  /// Renders controls and borders for the object
  /// @param {CanvasRenderingContext2D} ctx Context to render on
  /// @param {Object} [styleOverride] properties to override the object style
  /// @param {Object} [childrenOverride] properties to override the children overrides
  @override
  void $renderControls(
    web.CanvasRenderingContext2D ctx, [
    ControlRenderingStyleOverride? styleOverride,
    ControlRenderingStyleOverride? childrenOverride,
  ]) {
    ctx.save();
    ctx.globalAlpha = isMoving == true ? borderOpacityWhenMoving : 1;
    final options = <String, dynamic>{
      'hasControls': false,
      ...?childrenOverride,
      'forActiveSelection': true,
    };
    for (var i = 0; i < $objects.length; i++) {
      $objects[i].$renderControls(ctx, options);
    }
    super.$renderControls(ctx, styleOverride);
    ctx.restore();
  }

  /// TS: inherited `static fromObject` (`new this(...)`).
  ///
  /// PORT NOTE: reassignable like [Group.fromObject] (in TS a reassigned
  /// `Group.fromObject` is inherited by `ActiveSelection`; the data-updaters
  /// extension wraps both). Default: [$defaultFromObject].
  static Future<ActiveSelection> Function(
    Map<String, dynamic> object, [
    Map<String, dynamic>? abortable,
  ]) fromObject = $defaultFromObject;

  /// Default implementation of [fromObject].
  static Future<ActiveSelection> $defaultFromObject(
    Map<String, dynamic> object, [
    Map<String, dynamic>? abortable,
  ]) =>
      Group.$fromObjectWith<ActiveSelection>(object, abortable,
          (objects, options) => ActiveSelection(objects, options));
}
