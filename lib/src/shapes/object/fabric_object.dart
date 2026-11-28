// Port of fabric.js `src/shapes/Object/FabricObject.ts`.
//
// PORT NOTE: TS statics are inherited (`FabricObject.cacheProperties` is the
// same array as the base class one). Dart statics are not, so the statics of
// this class are getters/setters delegating to the base classes' storage, so
// that mutating `FabricObject.cacheProperties` / `FabricObject.ownDefaults`
// behaves like in TS.

import 'fabric_object_svg_export_mixin.dart';
import 'interactive_object.dart';
import 'object.dart';

export 'default_values.dart' show cacheProperties;

class FabricObject extends InteractiveFabricObject
    with FabricObjectSVGExportMixin {
  /// TS: inherited `static type = 'FabricObject'`.
  static const String classType = BaseFabricObject.classType;

  /// TS: inherited `static stateProperties`.
  static List<String> get stateProperties => BaseFabricObject.stateProperties;
  static set stateProperties(List<String> value) =>
      BaseFabricObject.stateProperties = value;

  /// TS: inherited `static cacheProperties`.
  static List<String> get cacheProperties => BaseFabricObject.cacheProperties;
  static set cacheProperties(List<String> value) =>
      BaseFabricObject.cacheProperties = value;

  /// TS: inherited `static customProperties`.
  static List<String> get customProperties =>
      BaseFabricObject.customProperties;
  static set customProperties(List<String> value) =>
      BaseFabricObject.customProperties = value;

  /// TS: inherited `static colorProperties`.
  static List<String> get colorProperties => BaseFabricObject.colorProperties;
  static set colorProperties(List<String> value) =>
      BaseFabricObject.colorProperties = value;

  /// TS: inherited `static ownDefaults` (= `InteractiveFabricObject.ownDefaults`).
  static Map<String, dynamic> get ownDefaults =>
      InteractiveFabricObject.ownDefaults;
  static set ownDefaults(Map<String, dynamic> value) =>
      InteractiveFabricObject.ownDefaults = value;

  /// TS: inherited `static getDefaults()`.
  static Map<String, dynamic> getDefaults() =>
      InteractiveFabricObject.getDefaults();

  /// TS: inherited `static createControls()`.
  static Map<String, dynamic> createControls() =>
      InteractiveFabricObject.createControls();

  /// Constructor
  /// @param {Object} [options] Options object
  FabricObject([super.options]);

  /// TS: inherited `static fromObject`.
  static Future<FabricObject> fromObject(Map<String, dynamic> object,
      [Map<String, dynamic>? options]) {
    return BaseFabricObject.$fromObject<FabricObject>(
      object,
      options: options,
      create: (o) => FabricObject(o),
    );
  }
}
