// Port of fabric.js `src/Collection.ts`.
//
// PORT NOTES:
// * `createCollectionMixin(Base)` becomes `mixin Collection on CommonMethods`
//   (PORTING_GUIDE §9): `StaticCanvas extends CommonMethods with Collection`,
//   `Group extends FabricObject with Collection`.
// * TS rest parameters (`add(...objects)`, `insertAt(index, ...objects)`,
//   `remove(...objects)`, `getObjects(...types)`) take a `List`.

import 'common_methods.dart';
import 'point.dart';
import 'typedefs.dart';
import 'util/internals/remove_from_array.dart';
import 'shapes/object/fabric_object.dart';
import 'shapes/object/interactive_object.dart';

/// TS: `isCollection(fabricObject): fabricObject is Group | ActiveSelection`
bool isCollection(Object? fabricObject) {
  return fabricObject != null && fabricObject is Collection;
}

mixin Collection on CommonMethods {
  /// @type {FabricObject[]}
  /// @TODO needs to end up in the constructor too
  List<FabricObject> $objects = <FabricObject>[];

  @override
  Object? getProperty(String key) {
    switch (key) {
      case '_objects':
        return $objects;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case '_objects':
        $objects = value == null
            ? <FabricObject>[]
            : List<FabricObject>.from(value as List);
        break;
      default:
        super.setProperty(key, value);
    }
  }

  @override
  bool hasProperty(String key) => key == '_objects' || super.hasProperty(key);

  void $onObjectAdded(FabricObject object) {
    // subclasses should override this method
  }

  void $onObjectRemoved(FabricObject object) {
    // subclasses should override this method
  }

  void $onStackOrderChanged(FabricObject object) {
    // subclasses should override this method
  }

  /// Adds objects to collection
  /// Objects should be instances of (or inherit from) FabricObject
  /// @param {...FabricObject[]} objects to add
  /// @returns {number} new array length
  int add(List<FabricObject> objects) {
    $objects.addAll(objects);
    final size = $objects.length;
    for (final object in objects) {
      $onObjectAdded(object);
    }
    return size;
  }

  /// Inserts an object into collection at specified index
  /// @param {number} index Index to insert object at
  /// @param {...FabricObject[]} objects Object(s) to insert
  /// @returns {number} new array length
  int insertAt(int index, List<FabricObject> objects) {
    $objects.insertAll(_spliceIndex(index), objects);
    for (final object in objects) {
      $onObjectAdded(object);
    }
    return $objects.length;
  }

  /// Removes objects from a collection, then renders canvas (if `renderOnAddRemove` is not `false`)
  /// @private
  /// @param {...FabricObject[]} objects objects to remove
  /// @returns {FabricObject[]} removed objects
  List<FabricObject> remove(List<FabricObject> objects) {
    final array = $objects, removed = <FabricObject>[];
    for (final object in objects) {
      final index = array.indexOf(object);
      // only call onObjectRemoved if an object was actually removed
      if (index != -1) {
        array.removeAt(index);
        removed.add(object);
        $onObjectRemoved(object);
      }
    }
    return removed;
  }

  /// Executes given function for each object in this group
  /// A simple shortcut for getObjects().forEach, before es6 was more complicated,
  /// now is just a shortcut.
  /// @param {Function} callback
  ///                   Callback invoked with current object as first argument,
  ///                   index - as second and an array of all objects - as third.
  void forEachObject(
    void Function(FabricObject object, int index, List<FabricObject> array)
        callback,
  ) {
    final objects = getObjects();
    for (var index = 0; index < objects.length; index++) {
      callback(objects[index], index, objects);
    }
  }

  /// Returns an array of children objects of this instance
  /// @param {...String} [types] When specified, only objects of these types are returned
  /// @return {Array}
  List<FabricObject> getObjects([List<String> types = const <String>[]]) {
    if (types.isEmpty) {
      return <FabricObject>[...$objects];
    }
    return $objects.where((o) => o.isType(types)).toList();
  }

  /// Returns object at specified index
  /// @param {Number} index
  /// @return {Object} object at index
  FabricObject? item(int index) {
    return index >= 0 && index < $objects.length ? $objects[index] : null;
  }

  /// Returns true if collection contains no objects
  /// @return {Boolean} true if collection is empty
  bool isEmpty() {
    return $objects.isEmpty;
  }

  /// Returns a size of a collection (i.e: length of an array containing its objects)
  /// @return {Number} Collection size
  int size() {
    return $objects.length;
  }

  /// Returns true if collection contains an object.\
  /// **Prefer using {@link FabricObject#isDescendantOf} for performance reasons**
  /// instead of `a.contains(b)` use `b.isDescendantOf(a)`
  /// @param {Object} object Object to check against
  /// @param {Boolean} [deep=false] `true` to check all descendants, `false` to check only `_objects`
  /// @return {Boolean} `true` if collection contains an object
  bool contains(FabricObject object, [bool deep = false]) {
    if ($objects.contains(object)) {
      return true;
    } else if (deep) {
      return $objects.any(
        (obj) =>
            obj is Collection && (obj as Collection).contains(object, true),
      );
    }
    return false;
  }

  /// Returns number representation of a collection complexity
  /// @return {Number} complexity
  int complexity() {
    return $objects.fold<int>(0, (memo, current) {
      memo += current.complexity();
      return memo;
    });
  }

  /// Moves an object or the objects of a multiple selection
  /// to the bottom of the stack of drawn objects
  /// @param {fabric.Object} object Object to send to back
  /// @returns {boolean} true if change occurred
  bool sendObjectToBack(FabricObject? object) {
    if (object == null ||
        ($objects.isNotEmpty && identical(object, $objects[0]))) {
      return false;
    }
    removeFromArray($objects, object);
    $objects.insert(0, object);
    $onStackOrderChanged(object);
    return true;
  }

  /// Moves an object or the objects of a multiple selection
  /// to the top of the stack of drawn objects
  /// @param {fabric.Object} object Object to send
  /// @returns {boolean} true if change occurred
  bool bringObjectToFront(FabricObject? object) {
    if (object == null ||
        ($objects.isNotEmpty && identical(object, $objects.last))) {
      return false;
    }
    removeFromArray($objects, object);
    $objects.add(object);
    $onStackOrderChanged(object);
    return true;
  }

  /// Moves an object or a selection down in stack of drawn objects
  /// An optional parameter, `intersecting` allows to move the object in behind
  /// the first intersecting object. Where intersection is calculated with
  /// bounding box. If no intersection is found, there will not be change in the
  /// stack.
  /// @param {fabric.Object} object Object to send
  /// @param {boolean} [intersecting] If `true`, send object behind next lower intersecting object
  /// @returns {boolean} true if change occurred
  bool sendObjectBackwards(FabricObject? object, [bool intersecting = false]) {
    if (object == null) {
      return false;
    }
    final idx = $objects.indexOf(object);
    if (idx != 0) {
      // if object is not on the bottom of stack
      final newIdx = findNewLowerIndex(object, idx, intersecting);
      removeFromArray($objects, object);
      $objects.insert(_spliceIndex(newIdx), object);
      $onStackOrderChanged(object);
      return true;
    }
    return false;
  }

  /// Moves an object or a selection up in stack of drawn objects
  /// An optional parameter, intersecting allows to move the object in front
  /// of the first intersecting object. Where intersection is calculated with
  /// bounding box. If no intersection is found, there will not be change in the
  /// stack.
  /// @param {fabric.Object} object Object to send
  /// @param {boolean} [intersecting] If `true`, send object in front of next upper intersecting object
  /// @returns {boolean} true if change occurred
  bool bringObjectForward(FabricObject? object, [bool intersecting = false]) {
    if (object == null) {
      return false;
    }
    final idx = $objects.indexOf(object);
    if (idx != $objects.length - 1) {
      // if object is not on top of stack (last item in an array)
      final newIdx = findNewUpperIndex(object, idx, intersecting);
      removeFromArray($objects, object);
      $objects.insert(_spliceIndex(newIdx), object);
      $onStackOrderChanged(object);
      return true;
    }
    return false;
  }

  /// Moves an object to specified level in stack of drawn objects
  /// @param {fabric.Object} object Object to send
  /// @param {number} index Position to move to
  /// @returns {boolean} true if change occurred
  bool moveObjectTo(FabricObject object, int index) {
    if (index >= 0 &&
        index < $objects.length &&
        identical(object, $objects[index])) {
      return false;
    }
    removeFromArray($objects, object);
    $objects.insert(_spliceIndex(index), object);
    $onStackOrderChanged(object);
    return true;
  }

  int findNewLowerIndex(FabricObject object, int idx,
      [bool intersecting = false]) {
    int newIdx;

    if (intersecting) {
      newIdx = idx;
      // traverse down the stack looking for the nearest intersecting object
      for (var i = idx - 1; i >= 0; --i) {
        if (object.isOverlapping($objects[i])) {
          newIdx = i;
          break;
        }
      }
    } else {
      newIdx = idx - 1;
    }

    return newIdx;
  }

  int findNewUpperIndex(FabricObject object, int idx,
      [bool intersecting = false]) {
    int newIdx;

    if (intersecting) {
      newIdx = idx;
      // traverse up the stack looking for the nearest intersecting object
      for (var i = idx + 1; i < $objects.length; ++i) {
        if (object.isOverlapping($objects[i])) {
          newIdx = i;
          break;
        }
      }
    } else {
      newIdx = idx + 1;
    }

    return newIdx;
  }

  /// Given a bounding box, return all the objects of the collection that are contained in the bounding box.
  /// If `includeIntersecting` is true, return also the objects that intersect the bounding box as well.
  /// This is meant to work with selection. Is not a generic method.
  /// @param {TBBox} bbox a bounding box in scene coordinates
  /// @param {{ includeIntersecting?: boolean }} options an object with includeIntersecting
  /// @returns array of objects contained in the bounding box, ordered from top to bottom stacking wise
  List<InteractiveFabricObject> collectObjects(
    TBBox bbox, {
    bool includeIntersecting = true,
  }) {
    final objects = <InteractiveFabricObject>[],
        tl = Point(bbox.left, bbox.top),
        br = tl.add(Point(bbox.width, bbox.height));

    // we iterate reverse order to collect top first in case of click.
    for (var i = $objects.length - 1; i >= 0; i--) {
      final InteractiveFabricObject object = $objects[i];
      if (object.selectable &&
          object.visible &&
          ((includeIntersecting && object.intersectsWithRect(tl, br)) ||
              object.isContainedWithinRect(tl, br) ||
              (includeIntersecting && object.containsPoint(tl)) ||
              (includeIntersecting && object.containsPoint(br)))) {
        objects.add(object);
      }
    }

    return objects;
  }

  /// JS `Array#splice(start, ...)` clamps / resolves negative start indexes.
  int _spliceIndex(int index) {
    final len = $objects.length;
    if (index < 0) {
      final i = len + index;
      return i < 0 ? 0 : i;
    }
    return index > len ? len : index;
  }
}
