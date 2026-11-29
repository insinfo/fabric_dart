// Port of fabric.js `packages/data-updaters/src/origins/index.ts`.
//
// PORT NOTES:
// * TS wraps functions with any arguments (`(...args: any[]) => Promise<T>`);
//   in Dart the wrapped function has the `Klass.fromObject` signature
//   `(serializedObject, [options])` ([TFromObjectFn]).
// * TS reassigns the statics `BaseFabricObject._fromObject`,
//   `FabricImage.fromObject` and `Group.fromObject`. In Dart those statics are
//   reassignable fields (`BaseFabricObject.$fromObject`,
//   `FabricImage.fromObject`, `Group.fromObject`), read at call time by every
//   `Klass.fromObject`. `$fromObject` is generic
//   and has named parameters, so it is wrapped by an adapter that forwards
//   them to the same [originUpdaterWrapper] logic.
// * The Dart class registry stores the `fromObject` value read at
//   registration (TS stores the class), so the registry entries of
//   `FabricImage` and `Group` are updated too (see `registry_sync.dart`).
// * In TS `ActiveSelection` inherits the wrapped `Group.fromObject` (called
//   with `this = ActiveSelection`); in Dart `ActiveSelection.fromObject` is
//   its own reassignable static, so it is wrapped the same way.
// * TS defaults the destructured `originX`/`originY` only when `undefined`;
//   a serialized map has no `undefined`, so `null`/missing get the default.

import '../../../point.dart';
import '../../../shapes/active_selection.dart';
import '../../../shapes/group.dart';
import '../../../shapes/image.dart';
import '../../../shapes/object/object.dart';
import '../../../typedefs.dart';
import '../registry_sync.dart';

/// TS `(...args: any[]) => Promise<T>` for a `fromObject` function.
typedef TFromObjectFn<T> = Future<T> Function(
    Map<String, dynamic> serializedObject,
    [Map<String, dynamic>? options]);

/// Updates the fromObject function of a class to return a version that can restore old data
/// with values of originX and originY that are different from 'center', 'center'
/// Used to upgrade from fabric 6 to fabric 7
/// @param originalFn the original fromObject function of an object,
/// @param defaultOriginX optional default value for non exported originX,
/// @param defaultOriginY optional default value for non exported originY,
/// @returns a wrapped fromObject function for the object
TFromObjectFn<T> originUpdaterWrapper<T extends BaseFabricObject>(
  TFromObjectFn<T> originalFn, [
  TOriginX? defaultOriginX,
  TOriginY? defaultOriginY,
]) =>
    (Map<String, dynamic> serializedObject,
        [Map<String, dynamic>? options]) async {
      // we default to left and top because those are defaults before deprecation
      final TOriginX originX =
          serializedObject['originX'] ?? defaultOriginX ?? 'left';
      final TOriginY originY =
          serializedObject['originY'] ?? defaultOriginY ?? 'top';
      // and we do not want to pass those properties on the object anymore
      serializedObject.remove('originX');
      serializedObject.remove('originY');
      final originalObject = await originalFn(serializedObject, options);
      final actualPosition = Point(originalObject.left, originalObject.top);
      originalObject.setPositionByOrigin(actualPosition, originX, originY);
      return originalObject;
    };

/// Adapter of [originUpdaterWrapper] for the generic
/// `BaseFabricObject.$fromObject` (TS `static _fromObject`).
TFromObjectImpl _originUpdaterImplWrapper(
  TFromObjectImpl originalFn,
  TOriginX? defaultOriginX,
  TOriginY? defaultOriginY,
) =>
    <T>(
      Map<String, dynamic> object, {
      Map<String, dynamic>? options,
      String? extraParam,
      T Function(Map<String, dynamic> options)? create,
      T Function(dynamic extra, Map<String, dynamic> options)? createWithExtra,
    }) async {
      final wrapped = originUpdaterWrapper<BaseFabricObject>(
        (serializedObject, [_]) async => await originalFn<T>(
          serializedObject,
          options: options,
          extraParam: extraParam,
          create: create,
          createWithExtra: createWithExtra,
        ) as BaseFabricObject,
        defaultOriginX,
        defaultOriginY,
      );
      return await wrapped(object, options) as T;
    };

/// Wraps and override the current fabricJS fromObject static functions
/// Used to upgrade from fabric 7 to fabric 8
/// If you used to export with includeDefaultValues = false, you have to specify
/// which were yours default origins values
/// @param originX optional default value for non exported originX,
/// @param originY optional default value for non exported originY,
void installOriginWrapperUpdater([TOriginX? originX, TOriginY? originY]) {
  BaseFabricObject.$fromObject = _originUpdaterImplWrapper(
    BaseFabricObject.$fromObject,
    originX,
    originY,
  );
  // FabricImage and Group do not use _fromObject
  final imageFromObject = FabricImage.fromObject;
  FabricImage.fromObject = originUpdaterWrapper<FabricImage>(
    imageFromObject,
    originX,
    originY,
  );
  replaceRegisteredFromObject(imageFromObject, FabricImage.fromObject);
  final groupFromObject = Group.fromObject;
  Group.fromObject = originUpdaterWrapper<Group>(
    groupFromObject,
    originX,
    originY,
  );
  replaceRegisteredFromObject(groupFromObject, Group.fromObject);
  // TS: ActiveSelection inherits the wrapped Group.fromObject.
  final activeSelectionFromObject = ActiveSelection.fromObject;
  ActiveSelection.fromObject = originUpdaterWrapper<ActiveSelection>(
    activeSelectionFromObject,
    originX,
    originY,
  );
  replaceRegisteredFromObject(
      activeSelectionFromObject, ActiveSelection.fromObject);
}
