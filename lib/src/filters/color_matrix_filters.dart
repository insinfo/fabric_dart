// Port of fabric.js `src/filters/ColorMatrixFilters.ts`.
//
// PORT NOTE: TS builds these classes at runtime with
// `createColorMatrixFilter(key, matrix)` (anonymous `class extends
// ColorMatrix`). Dart cannot create classes at runtime, so the built-in ones
// (Brownie, Vintage, Kodachrome, Technicolor, Polaroid, Sepia, BlackWhite)
// are concrete classes extending [FixedColorMatrixFilter]; their registration
// lives in `register_defaults.dart`. [createColorMatrixFilter] is kept for
// user-defined filters and returns a registry entry (factory) instead of a
// class.

import '../class_registry.dart';
import 'color_matrix.dart';
import 'typedefs.dart';

/// Common base of the classes produced by `createColorMatrixFilter`
/// (TS: the anonymous `class extends ColorMatrix`).
/// Own props: `{ colorsOnly: boolean }`.
abstract class FixedColorMatrixFilter extends ColorMatrix {
  FixedColorMatrixFilter([super.options]);

  @override
  Map<String, dynamic> toObject() {
    return {'type': type, 'colorsOnly': colorsOnly};
  }
}

/// Filter created at runtime by [createColorMatrixFilter].
class CustomColorMatrixFilter extends FixedColorMatrixFilter {
  CustomColorMatrixFilter(
    this.customType,
    TMatColorMatrix matrix, [
    Map<String, dynamic>? options,
  ])  : customDefaults = <String, dynamic>{
          'colorsOnly': false,
          'matrix': matrix,
        },
        super(options);

  /// TS: `static type = key`
  final String customType;

  /// TS: `static defaults = { colorsOnly: false, matrix }`
  final Map<String, dynamic> customDefaults;

  @override
  String get constructorType => customType;

  @override
  Map<String, dynamic> get constructorDefaults => customDefaults;
}

/// Creates (and registers under [key]) a color matrix filter type.
///
/// PORT NOTE: returns the registry entry; instances are created with
/// `(entry.create as dynamic)(options)` or `entry.fromObject!(object)`.
FabricClassEntry createColorMatrixFilter(String key, TMatColorMatrix matrix) {
  CustomColorMatrixFilter create([Map<String, dynamic>? options]) =>
      CustomColorMatrixFilter(key, matrix, options);
  final entry = FabricClassEntry(
    type: key,
    fromObject: (Map<String, dynamic> object,
            [Map<String, dynamic>? options]) async =>
        create(object),
    create: create,
  );
  classRegistry.setClass(entry, key);
  return entry;
}

class Brownie extends FixedColorMatrixFilter {
  Brownie([super.options]);

  static const String classType = 'Brownie';
  @override
  String get constructorType => classType;

  static Map<String, dynamic> defaults = <String, dynamic>{
    'colorsOnly': false,
    'matrix': <double>[
      0.5997, 0.34553, -0.27082, 0, 0.186, -0.0377, 0.86095, 0.15059, 0, //
      -0.1449, 0.24113, -0.07441, 0.44972, 0, -0.02965, 0, 0, 0, 1, 0,
    ],
  };
  @override
  Map<String, dynamic> get constructorDefaults => Brownie.defaults;

  static Future<Brownie> fromObject(
    Map<String, dynamic> object, [
    Map<String, dynamic>? options,
  ]) async {
    return Brownie(object);
  }
}

class Vintage extends FixedColorMatrixFilter {
  Vintage([super.options]);

  static const String classType = 'Vintage';
  @override
  String get constructorType => classType;

  static Map<String, dynamic> defaults = <String, dynamic>{
    'colorsOnly': false,
    'matrix': <double>[
      0.62793, 0.32021, -0.03965, 0, 0.03784, 0.02578, 0.64411, 0.03259, 0, //
      0.02926, 0.0466, -0.08512, 0.52416, 0, 0.02023, 0, 0, 0, 1, 0,
    ],
  };
  @override
  Map<String, dynamic> get constructorDefaults => Vintage.defaults;

  static Future<Vintage> fromObject(
    Map<String, dynamic> object, [
    Map<String, dynamic>? options,
  ]) async {
    return Vintage(object);
  }
}

class Kodachrome extends FixedColorMatrixFilter {
  Kodachrome([super.options]);

  static const String classType = 'Kodachrome';
  @override
  String get constructorType => classType;

  static Map<String, dynamic> defaults = <String, dynamic>{
    'colorsOnly': false,
    'matrix': <double>[
      1.12855, -0.39673, -0.03992, 0, 0.24991, -0.16404, 1.08352, -0.05498,
      0, //
      0.09698, -0.16786, -0.56034, 1.60148, 0, 0.13972, 0, 0, 0, 1, 0,
    ],
  };
  @override
  Map<String, dynamic> get constructorDefaults => Kodachrome.defaults;

  static Future<Kodachrome> fromObject(
    Map<String, dynamic> object, [
    Map<String, dynamic>? options,
  ]) async {
    return Kodachrome(object);
  }
}

class Technicolor extends FixedColorMatrixFilter {
  Technicolor([super.options]);

  static const String classType = 'Technicolor';
  @override
  String get constructorType => classType;

  static Map<String, dynamic> defaults = <String, dynamic>{
    'colorsOnly': false,
    'matrix': <double>[
      1.91252, -0.85453, -0.09155, 0, 0.04624, -0.30878, 1.76589, -0.10601,
      0, //
      -0.27589, -0.2311, -0.75018, 1.84759, 0, 0.12137, 0, 0, 0, 1, 0,
    ],
  };
  @override
  Map<String, dynamic> get constructorDefaults => Technicolor.defaults;

  static Future<Technicolor> fromObject(
    Map<String, dynamic> object, [
    Map<String, dynamic>? options,
  ]) async {
    return Technicolor(object);
  }
}

class Polaroid extends FixedColorMatrixFilter {
  Polaroid([super.options]);

  static const String classType = 'Polaroid';
  @override
  String get constructorType => classType;

  static Map<String, dynamic> defaults = <String, dynamic>{
    'colorsOnly': false,
    'matrix': <double>[
      1.438, -0.062, -0.062, 0, 0, -0.122, 1.378, -0.122, 0, 0, -0.016, //
      -0.016, 1.483, 0, 0, 0, 0, 0, 1, 0,
    ],
  };
  @override
  Map<String, dynamic> get constructorDefaults => Polaroid.defaults;

  static Future<Polaroid> fromObject(
    Map<String, dynamic> object, [
    Map<String, dynamic>? options,
  ]) async {
    return Polaroid(object);
  }
}

class Sepia extends FixedColorMatrixFilter {
  Sepia([super.options]);

  static const String classType = 'Sepia';
  @override
  String get constructorType => classType;

  static Map<String, dynamic> defaults = <String, dynamic>{
    'colorsOnly': false,
    'matrix': <double>[
      0.393, 0.769, 0.189, 0, 0, 0.349, 0.686, 0.168, 0, 0, 0.272, 0.534, //
      0.131, 0, 0, 0, 0, 0, 1, 0,
    ],
  };
  @override
  Map<String, dynamic> get constructorDefaults => Sepia.defaults;

  static Future<Sepia> fromObject(
    Map<String, dynamic> object, [
    Map<String, dynamic>? options,
  ]) async {
    return Sepia(object);
  }
}

class BlackWhite extends FixedColorMatrixFilter {
  BlackWhite([super.options]);

  static const String classType = 'BlackWhite';
  @override
  String get constructorType => classType;

  static Map<String, dynamic> defaults = <String, dynamic>{
    'colorsOnly': false,
    'matrix': <double>[
      1.5, 1.5, 1.5, 0, -1, 1.5, 1.5, 1.5, 0, -1, 1.5, 1.5, 1.5, 0, -1, 0, //
      0, 0, 1, 0,
    ],
  };
  @override
  Map<String, dynamic> get constructorDefaults => BlackWhite.defaults;

  static Future<BlackWhite> fromObject(
    Map<String, dynamic> object, [
    Map<String, dynamic>? options,
  ]) async {
    return BlackWhite(object);
  }
}
