// Port of fabric.js `src/LayoutManager/ActiveSelectionLayoutManager.ts`.

import '../shapes/group.dart';
import 'layout_manager.dart';
import 'layout_strategies/layout_strategy.dart';
import 'types.dart';

/// Today the LayoutManager class also takes care of subscribing event handlers
/// to update the group layout when the group is interactive and a transform is applied
/// to a child object.
/// The ActiveSelection is never interactive, but it could contain objects from
/// groups that are.
/// The standard LayoutManager would subscribe the children of the activeSelection to
/// perform layout changes to the active selection itself, what we need instead is that
/// the transformation applied to the active selection will trigger changes to the
/// original group of the children ( the one referenced under the parent property )
/// This subclass of the LayoutManager has a single duty to fill the gap of this difference.`
class ActiveSelectionLayoutManager extends LayoutManager {
  ActiveSelectionLayoutManager([LayoutStrategy? strategy]) : super(strategy);

  @override
  void subscribeTargets(RegistrationContext context) {
    final activeSelection = context.target;
    final parents = context.targets.fold<Set<Group>>(Set<Group>.identity(),
        (parents, target) {
      final parent = target.parent;
      if (parent != null) parents.add(parent);
      return parents;
    });
    for (final parent in parents) {
      parent.layoutManager.subscribeTargets(RegistrationContext(
        target: parent,
        targets: [activeSelection],
      ));
    }
  }

  /// unsubscribe from parent only if all its children were deselected
  @override
  void unsubscribeTargets(RegistrationContext context) {
    final activeSelection = context.target;
    final selectedObjects = activeSelection.getObjects();
    final parents = context.targets.fold<Set<Group>>(Set<Group>.identity(),
        (parents, target) {
      final parent = target.parent;
      if (parent != null) parents.add(parent);
      return parents;
    });
    for (final parent in parents) {
      if (!selectedObjects.any((object) => identical(object.parent, parent))) {
        parent.layoutManager.unsubscribeTargets(RegistrationContext(
          target: parent,
          targets: [activeSelection],
        ));
      }
    }
  }
}
