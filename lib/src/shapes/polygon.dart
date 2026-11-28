// Port of fabric.js `src/shapes/Polygon.ts`.

import 'package:web/web.dart' as web;

import '../point.dart';
import 'object/object.dart';
import 'polyline.dart';

class Polygon extends Polyline {
  static Map<String, dynamic> ownDefaults = polylineDefaultValues;
  @override
  Map<String, dynamic> get constructorOwnDefaults => Polygon.ownDefaults;

  static const String classType = 'Polygon';
  @override
  String get constructorType => classType;

  /// TS: Polygon inherits `Polyline.getDefaults()`, which spreads
  /// `Polyline.ownDefaults`.
  static Map<String, dynamic> getDefaults() => Polyline.getDefaults();

  /// TS: `constructor` inherited from Polyline (it assigns
  /// `Polyline.ownDefaults`, which is the same object as `Polygon.ownDefaults`).
  Polygon(List<XY> points, [Map<String, dynamic>? options])
      : super(points, options);

  @override
  bool isOpen() {
    return false;
  }

  /// List of attribute names to account for when parsing SVG element
  /// (TS: inherited `Polyline.ATTRIBUTE_NAMES`).
  static List<String> get ATTRIBUTE_NAMES => Polyline.ATTRIBUTE_NAMES;

  /// TS: inherited `Polyline.fromElement` (`new this(...)`).
  static Future<Polygon> fromElement(
    web.Element element, [
    Map<String, dynamic>? options,
    Map<String, dynamic>? cssRules,
  ]) async =>
      polylineFromElement<Polygon>(element, Polygon.ATTRIBUTE_NAMES, options,
          cssRules, (points, o) => Polygon(points, o));

  /// TS: inherited `Polyline.fromObject` (`this._fromObject(...)`).
  static Future<Polygon> fromObject(Map<String, dynamic> object,
          [Map<String, dynamic>? options]) =>
      BaseFabricObject.$fromObject<Polygon>(
        object,
        extraParam: 'points',
        createWithExtra: (extra, o) => Polygon(toXYList(extra), o),
      );
}
