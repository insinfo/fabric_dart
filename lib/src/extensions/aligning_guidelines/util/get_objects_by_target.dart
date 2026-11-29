// Port of fabric.js `packages/aligning-guidelines/src/util/get-objects-by-target.ts`.
//
// PORT NOTE: TS `o.constructor == Group` (exact class, subclasses such as
// ActiveSelection excluded) -> `o.runtimeType == Group`.

import '../../../collection.dart';
import '../../../shapes/active_selection.dart';
import '../../../shapes/group.dart';
import '../../../shapes/object/fabric_object.dart';

Set<FabricObject> getObjectsByTarget(FabricObject target) {
  final objects = <FabricObject>{};
  final canvas = target.canvas;
  if (canvas == null) return objects;
  final children =
      target is ActiveSelection ? target.getObjects() : <FabricObject>[target];

  (canvas as Collection).forEachObject((o, _, __) {
    if (!o.isOnScreen()) return;
    if (!o.visible) return;
    if (o.runtimeType == Group) {
      _collectObjectsByGroup(objects, o as Group);
      return;
    }
    objects.add(o);
  });

  _deleteObjectsByList(objects, children);
  return objects;
}

void _deleteObjectsByList(Set<FabricObject> objects, List<FabricObject> list) {
  for (final target in list) {
    if (target.runtimeType == Group) {
      _deleteObjectsByList(objects, (target as Group).getObjects());
    } else {
      objects.remove(target);
    }
  }
}

void _collectObjectsByGroup(Set<FabricObject> objects, Group g) {
  final children = g.getObjects();
  for (final child in children) {
    if (!child.visible) continue;
    if (child.runtimeType == Group) {
      _collectObjectsByGroup(objects, child as Group);
      continue;
    }
    objects.add(child);
  }
}
