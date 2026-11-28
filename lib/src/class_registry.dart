// Port of fabric.js `src/ClassRegistry.ts`.
//
// Dart cannot store a "class" and later call `new klass()` / `klass.fromObject`.
// The registry therefore stores a [FabricClassEntry]: a bundle of tear-offs
// (static `fromObject`, static `fromElement`, constructor `.new`).
//
// TS registers classes as an import side effect (`classRegistry.setClass(Rect)`
// at the bottom of each module). Dart has no module side effects, so ALL
// default registrations live in `register_defaults.dart`, which runs lazily
// the first time the top-level [classRegistry] is read.

import 'package:web/web.dart' as web;

import 'register_defaults.dart' show registerDefaultClasses;
import 'util/internals/console.dart';

/// TS `Klass.fromObject(object, options)` (shapes, filters, Gradient, Pattern,
/// Shadow, ...). `options` usually carries `signal` / `reviver`.
typedef FromObjectFn = Future<dynamic> Function(Map<String, dynamic> object,
    [Map<String, dynamic>? options]);

/// TS `Klass.fromElement(element, options, cssRules)` (SVG parsing).
typedef FromElementFn = Future<dynamic> Function(web.Element element,
    [Map<String, dynamic>? options, Map<String, dynamic>? cssRules]);

class FabricClassEntry {
  const FabricClassEntry({
    required this.type,
    this.fromObject,
    this.fromElement,
    this.create,
  });

  /// TS: `static type` of the class (e.g. `'Rect'`).
  final String type;

  /// TS: `static fromObject`.
  final FromObjectFn? fromObject;

  /// TS: `static fromElement`.
  final FromElementFn? fromElement;

  /// Constructor tear-off (e.g. `ActiveSelection.new`, `LayoutManager.new`).
  /// Called dynamically: `Function.apply(entry.create!, args)` or
  /// `(entry.create as dynamic)(...)`.
  final Function? create;
}

const String JSON = 'json';
const String SVG = 'svg';

class ClassRegistry {
  final Map<String, FabricClassEntry> json = <String, FabricClassEntry>{};
  final Map<String, FabricClassEntry> svg = <String, FabricClassEntry>{};

  bool has(String classType) => json.containsKey(classType);

  FabricClassEntry getClass(String classType) {
    final entry = json[classType];
    if (entry == null) {
      throw FabricError('No class registered for $classType');
    }
    return entry;
  }

  void setClass(FabricClassEntry entry, [String? classType]) {
    if (classType != null) {
      json[classType] = entry;
    } else {
      json[entry.type] = entry;
      // legacy
      json[entry.type.toLowerCase()] = entry;
    }
  }

  FabricClassEntry? getSVGClass(String svgTagName) => svg[svgTagName];

  void setSVGClass(FabricClassEntry entry, [String? svgTagName]) {
    svg[svgTagName ?? entry.type.toLowerCase()] = entry;
  }
}

/// Global registry. Lazily initialized (Dart top-level finals are lazy), at
/// which point every built-in class is registered.
final ClassRegistry classRegistry = registerDefaultClasses(ClassRegistry());
