// Port of fabric.js `src/util/misc/pick.ts`.

import '../../common_methods.dart';

/// Populates an object with properties of another object
/// @param {Object} source Source object
/// @param keys Property names to include
/// @returns object populated with the picked keys
///
/// [source] is a `Map` or a [CommonMethods] instance (read via `getProperty`).
Map<String, dynamic> pick(Object source, [List<String> keys = const []]) {
  final o = <String, dynamic>{};
  if (keys.isEmpty) return o;
  if (source is Map) {
    for (final key in keys) {
      if (source.containsKey(key)) {
        o[key] = source[key];
      }
    }
  } else if (source is CommonMethods) {
    for (final key in keys) {
      // TS: `key in source` (declared fields always exist on the instance)
      final value = source.getProperty(key);
      if (value != null || source.hasProperty(key)) {
        o[key] = value;
      }
    }
  }
  return o;
}

Map<String, dynamic> pickBy(
  Map<String, dynamic> source,
  bool Function(dynamic value, String key, Map<String, dynamic> collection)
      predicate,
) {
  final o = <String, dynamic>{};
  for (final key in source.keys) {
    if (predicate(source[key], key, source)) {
      o[key] = source[key];
    }
  }
  return o;
}
