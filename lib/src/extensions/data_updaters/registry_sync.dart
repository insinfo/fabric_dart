// Dart-only helper of the data-updaters extension (no TS counterpart).
//
// PORT NOTE: the TS class registry stores the class itself, so after
// `Klass.fromObject = wrapper(Klass.fromObject)` the registry
// (`classRegistry.getClass(type).fromObject`) already returns the wrapped
// function. The Dart registry stores a `FabricClassEntry` holding the
// `fromObject` value read at registration time, so every entry whose
// `fromObject` is the replaced function is re-registered with the new one.

import '../../class_registry.dart';

/// Replaces [oldFn] by [newFn] in every `classRegistry` entry (all keys).
void replaceRegisteredFromObject(Function oldFn, FromObjectFn newFn) {
  final keys = [
    for (final e in classRegistry.json.entries)
      if (e.value.fromObject == oldFn) e.key,
  ];
  for (final key in keys) {
    final entry = classRegistry.json[key]!;
    classRegistry.setClass(
      FabricClassEntry(
        type: entry.type,
        fromObject: newFn,
        fromElement: entry.fromElement,
        create: entry.create,
      ),
      key,
    );
  }
}
