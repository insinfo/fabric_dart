// Port of fabric.js `src/CommonMethods.ts`.
//
// Dynamic property access contract (see doc/PORTING_GUIDE.md §3):
// fabric.js reads/writes instance properties by string key all over the place
// (`this[key] = value`, `pick(this, keys)`, `stateProperties`, `animate`,
// `toObject`, `Object.assign(this, defaults)`...). Dart has no reflection, so
// every class that declares fields overrides [getProperty] / [setProperty] with
// a `switch` over its OWN keys and falls back to `super`. Keys that no class
// knows are stored in [extraProperties], so arbitrary custom properties
// (`obj.set('id', 'abc')`) keep working like in JS.

import 'observable.dart';

/// Converts a JSON-ish value to `double` (JS numbers can arrive as `int`).
double toDouble(Object? value, [double fallback = 0]) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? fallback;
  return fallback;
}

/// Nullable variant of [toDouble].
double? toDoubleOrNull(Object? value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}

/// Converts a JSON-ish list of numbers to `List<double>`.
List<double> toDoubleList(Object? value) {
  if (value is List<double>) return value;
  if (value is List) return value.map((e) => toDouble(e)).toList();
  return <double>[];
}

/// Nullable variant of [toDoubleList].
List<double>? toDoubleListOrNull(Object? value) =>
    value == null ? null : toDoubleList(value);

class CommonMethods extends Observable {
  /// Storage for properties that no class declares as a Dart field
  /// (custom user properties, e.g. `obj.set('id', 'x')`).
  final Map<String, dynamic> extraProperties = <String, dynamic>{};

  /// Raw read of a property by its fabric.js (TS) name.
  /// TS equivalent: `this[key]`.
  ///
  /// Subclasses override with a `switch` on their own keys and end with
  /// `default: return super.getProperty(key);`.
  Object? getProperty(String key) => extraProperties[key];

  /// Raw write of a property by its fabric.js (TS) name, without side effects.
  /// TS equivalent: `this[key] = value`.
  ///
  /// Subclasses override with a `switch` on their own keys (coercing values,
  /// e.g. `left = toDouble(value)`) and end with
  /// `default: super.setProperty(key, value);`.
  void setProperty(String key, Object? value) {
    extraProperties[key] = value;
  }

  /// Whether [key] is a known property (declared field or extra property).
  bool hasProperty(String key) => extraProperties.containsKey(key);

  /// TS: `Object.assign(this, props)` — raw assignment, no side effects.
  void assign(Map<String, dynamic>? props) {
    if (props == null) return;
    // PORT NOTE (perf): a key loop instead of `props.forEach(setProperty)`
    // avoids the bound tear-off and the closure call per entry.
    for (final key in props.keys) {
      setProperty(key, props[key]);
    }
  }

  /// Sets object's properties from options, for initialization only.
  /// TS: `protected _setOptions(options = {})`
  void $setOptions([Map<String, dynamic>? options]) {
    if (options == null) return;
    for (final prop in options.keys.toList()) {
      set(prop, options[prop]);
    }
  }

  /// TS: `_setObject(obj)`
  void $setObject(Map<String, dynamic> obj) {
    for (final prop in obj.keys.toList()) {
      $set(prop, obj[prop]);
    }
  }

  /// Sets property to a given value.
  /// [key] is a `String` property name or a `Map<String, dynamic>` of
  /// properties (in which case [value] is ignored).
  CommonMethods set(Object key, [Object? value]) {
    if (key is Map) {
      $setObject(
          key is Map<String, dynamic> ? key : Map<String, dynamic>.from(key));
    } else {
      $set(key as String, value);
    }
    return this;
  }

  /// TS: `_set(key, value)` — subclasses override to add side effects.
  /// Return type is `dynamic` because subclasses return `this` (TS chains).
  dynamic $set(String key, Object? value) {
    setProperty(key, value);
    return this;
  }

  /// Toggles specified boolean property.
  CommonMethods toggle(String property) {
    final value = get(property);
    if (value is bool) {
      set(property, !value);
    }
    return this;
  }

  /// Basic getter. TS: `get(property)`.
  dynamic get(String property) => getProperty(property);
}
