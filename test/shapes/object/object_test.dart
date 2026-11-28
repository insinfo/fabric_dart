// Port of fabric.js `src/shapes/Object/Object.spec.ts`.
//
// In the TS spec `FabricObject` is imported from `./Object` (the base class,
// `BaseFabricObject` in the port) while `Object` comes from the package index
// (the final `FabricObject` class).
@TestOn('browser')
library;

import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:fabric_dart/src/canvas/static_canvas.dart';
import 'package:fabric_dart/src/config.dart';
import 'package:fabric_dart/src/constants.dart' show VERSION;
import 'package:fabric_dart/src/observable.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/shadow.dart';
import 'package:fabric_dart/src/shapes/active_selection.dart';
import 'package:fabric_dart/src/shapes/group.dart';
import 'package:fabric_dart/src/shapes/image.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:fabric_dart/src/shapes/object/interactive_object.dart';
import 'package:fabric_dart/src/shapes/object/object.dart';
import 'package:fabric_dart/src/shapes/object/object_geometry.dart';
import 'package:fabric_dart/src/shapes/rect.dart';
import 'package:fabric_dart/src/typedefs.dart';
import 'package:fabric_dart/src/util/animation/animation_registry.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

import '../../support/matchers.dart';

class Moo extends BaseFabricObject {
  static const String classType = 'Moo';
  @override
  String get constructorType => classType;
}

/// TS `object.needsItsOwnCache = function () { ... }`.
class _NeedsCacheObject extends BaseFabricObject {
  _NeedsCacheObject();
  bool Function()? needsItsOwnCacheOverride;

  @override
  bool needsItsOwnCache() =>
      needsItsOwnCacheOverride?.call() ?? super.needsItsOwnCache();
}

/// TS mock group `{ isOnACache: function () { return x; } }`.
class _MockParent extends Group {
  _MockParent(this.onACache) : super();
  final bool onACache;

  @override
  bool isOnACache() => onACache;
}

/// TS `object.off = () => { off = true; }`.
class _OffSpyObject extends BaseFabricObject {
  _OffSpyObject([super.options]);
  void Function()? offOverride;

  @override
  void off([String? eventName, TEventCallback? handler]) {
    if (offOverride != null) {
      offOverride!();
      return;
    }
    super.off(eventName, handler);
  }
}

/// TS `vi.spyOn(cObj, 'toCanvasElement').mockReturnValue(canvasEl)`.
class _ToCanvasElementSpyRect extends Rect {
  _ToCanvasElementSpyRect([super.options]);
  web.HTMLCanvasElement? mockReturnValue;

  @override
  web.HTMLCanvasElement toCanvasElement(
          [ObjectToCanvasElementOptions? options]) =>
      mockReturnValue ?? super.toCanvasElement(options);
}

void _expectDims(TCacheCanvasDimensions dims, Map<String, num> expected,
    [String? reason]) {
  expect(<String, num>{
    'width': dims.width,
    'height': dims.height,
    'zoomX': dims.zoomX,
    'zoomY': dims.zoomY,
    'x': dims.x,
    'y': dims.y,
  }, equals(expected), reason: reason);
}

/// TS `toEqual` between two `oCoords` records (deep equality).
Map<String, Object> _oCoordsData(Map<String, TOCoord> coords) => {
      for (final e in coords.entries)
        e.key: [
          e.value.x,
          e.value.y,
          for (final c in [e.value.corner, e.value.touchCorner])
            for (final p in [c.tl, c.tr, c.bl, c.br]) ...[p.x, p.y],
        ],
    };

List<double>? _aCoordsData(TACoords? a) => a == null
    ? null
    : [
        for (final p in [a.tl, a.tr, a.bl, a.br]) ...[p.x, p.y]
      ];

void main() {
  group('Object', () {
    final canvas = StaticCanvas(null, {'enableRetinaScaling': false});

    tearDown(() {
      config.configure({
        'perfLimitSizeTotal': 2097152,
        'maxCacheSideLimit': 4096,
        'minCacheSideLimit': 256,
        'devicePixelRatio': 1,
      });
      canvas.enableRetinaScaling = false;
      canvas.setZoom(1);
      canvas.clear();
      canvas.backgroundColor = ''; // Canvas.prototype.backgroundColor
      canvas.calcOffset();
    });

    test('tests constructor & properties', () {
      final cObj = BaseFabricObject();
      expect(cObj, isNotNull);
      expect(cObj, isA<BaseFabricObject>());
      expect(cObj.runtimeType, BaseFabricObject);

      expect(cObj.constructorType, 'FabricObject');
      expect(cObj.includeDefaultValues, isTrue);

      //TODO: Add message 'object caching default value'
      expect(cObj.objectCaching, isTrue);
    });
    test('rotate with centered rotation', () {
      final fObj = BaseFabricObject({
        'originX': 'left',
        'centeredRotation': true,
        'width': 10,
        'height': 10,
        'strokeWidth': 0,
      });
      // test starting defaul values before change
      expect(fObj.angle, 0);
      expect(fObj.top, 0);
      expect(fObj.left, 0);
      fObj.rotate(180);
      // test that angle has been changed
      expect(fObj.angle, 180);
      // test that top changed because of centered rotation
      expect(fObj.top, 0);
      // test that left changed because of centered rotation
      expect(fObj.left, 10);
    });
    test('rotate with origin rotation', () {
      final fObj = BaseFabricObject({
        'centeredRotation': false,
        'width': 10,
        'height': 10,
        'strokeWidth': 0,
      });
      // test starting defaul values before change
      expect(fObj.angle, 0);
      expect(fObj.top, 0);
      expect(fObj.left, 0);
      fObj.rotate(180);
      // test that angle has been changed
      expect(fObj.angle, 180);
      // top and left are still 0, 0
      expect(fObj.top, 0);
      expect(fObj.left, 0);
    });
    test('rotate with centered rotation but origin set to center', () {
      final fObj = BaseFabricObject({
        'centeredRotation': true,
        'originX': 'center',
        'originY': 'center',
        'width': 10,
        'height': 10,
        'strokeWidth': 0,
      });
      // test starting defaul values before change
      expect(fObj.angle, 0);
      expect(fObj.top, 0);
      expect(fObj.left, 0);
      fObj.rotate(180);
      // test that angle has been changed
      expect(fObj.angle, 180);
      // test that left is unchanged because of origin being center
      expect(fObj.top, 0);
      expect(fObj.left, 0);
    });
    group('needsItsOwnCache', () {
      test('returns false for default values', () {
        final rect = Rect({'width': 100, 'height': 100});
        expect(rect.needsItsOwnCache(), isFalse);
      });
      test('returns true when a clipPath is present', () {
        final rect = Rect({'width': 100, 'height': 100});
        rect.clipPath = Rect({'width': 50, 'height': 50});
        expect(rect.needsItsOwnCache(), isTrue);
      });
      test('returns true when paintFirst is stroke and there is a shadow', () {
        final rect = Rect({'width': 100, 'height': 100});
        rect.paintFirst = 'stroke';
        rect.stroke = 'black';
        rect.shadow = Shadow({'color': 'green'});
        expect(rect.needsItsOwnCache(), isTrue);
      });
      test('returns false when paintFirst is stroke and there is no shadow',
          () {
        final rect = Rect({'width': 100, 'height': 100});
        rect.paintFirst = 'stroke';
        rect.stroke = 'black';
        rect.shadow = null;
        expect(rect.needsItsOwnCache(), isFalse);
      });
      test('returns false when paintFirst is stroke but no stroke', () {
        final rect = Rect({'width': 100, 'height': 100});
        rect.paintFirst = 'stroke';
        rect.stroke = '';
        rect.shadow = Shadow({'color': 'green'});
        expect(rect.needsItsOwnCache(), isFalse);
      });
      test('returns false when paintFirst is stroke but no fill', () {
        final rect = Rect({'width': 100, 'height': 100});
        rect.paintFirst = 'stroke';
        rect.stroke = 'black';
        rect.fill = '';
        rect.shadow = Shadow({'color': 'green'});
        expect(rect.needsItsOwnCache(), isFalse);
      });
    });
    group('set method and dirty flag bubbling', () {
      test('when dirty is true it bubbles', () {
        final rect = Rect({'width': 100, 'height': 100});
        final group = Group([rect]);
        group.dirty = false;
        expect(group.dirty, isFalse);
        rect.set('dirty', true);
        expect(group.dirty, isTrue);
      });
      test('when dirty is false it does not bubble', () {
        final rect = Rect({'width': 100, 'height': 100});
        final group = Group([rect]);
        group.dirty = true;
        expect(group.dirty, isTrue);
        rect.set('dirty', false);
        expect(group.dirty, isTrue);
      });
      test('when dirty is true it bubbles to the parent', () {
        final rect = Rect({'width': 100, 'height': 100});
        rect.group = Group();
        rect.parent = Group();
        rect.group!.dirty = false;
        rect.parent!.dirty = false;
        rect.dirty = false;
        rect.set('dirty', true);
        expect(rect.group!.dirty, isFalse);
        expect(rect.parent!.dirty, isTrue);
      });
    });

    test('test strokeDashArray with an odd number of elements.', () {
      final dashArrayBase = <double>[1];
      final setLineDashCalls = <List<double>>[];
      // TS: `{ setLineDash: vi.fn() } as unknown as CanvasRenderingContext2D`
      final ctx = JSObject();
      ctx['setLineDash'] = ((JSArray<JSNumber> segments) {
        setLineDashCalls
            .add(segments.toDart.map((e) => e.toDartDouble).toList());
      }).toJS;
      final obj = BaseFabricObject({
        'strokeDashArray': [1],
      });
      obj.$setLineDash(ctx as web.CanvasRenderingContext2D, dashArrayBase);
      expect(setLineDashCalls, contains(equals(dashArrayBase)));
      expect(obj.strokeDashArray, equals([1]));
    });

    test('get', () {
      final cObj = BaseFabricObject({
        'left': 11,
        'top': 22,
        'width': 50,
        'height': 60,
        'opacity': 0.7,
      });

      expect(cObj.get('left'), 11, reason: 'should get left property');
      expect(cObj.get('top'), 22, reason: 'should get top property');
      expect(cObj.get('width'), 50, reason: 'should get width property');
      expect(cObj.get('height'), 60, reason: 'should get height property');
      expect(cObj.get('opacity'), 0.7, reason: 'should get opacity property');
    });

    test('set', () {
      final cObj = BaseFabricObject({
        'left': 11,
        'top': 22,
        'width': 50,
        'height': 60,
        'opacity': 0.7,
      });

      cObj.set('left', 12);
      cObj.set('top', 23);
      cObj.set('width', 51);
      cObj.set('height', 61);
      cObj.set('opacity', 0.5);

      expect(cObj.get('left'), 12, reason: 'left property should be updated');
      expect(cObj.get('top'), 23, reason: 'top property should be updated');
      expect(cObj.get('width'), 51, reason: 'width property should be updated');
      expect(cObj.get('height'), 61,
          reason: 'height property should be updated');
      expect(cObj.get('opacity'), 0.5,
          reason: 'opacity property should be updated');

      expect(identical(cObj.set('opacity', 0.5), cObj), isTrue,
          reason: 'set should be chainable');
    });

    test('set with object of prop/values', () {
      final cObj = BaseFabricObject({});

      expect(
          identical(cObj.set({'width': 99, 'height': 88, 'fill': 'red'}), cObj),
          isTrue,
          reason: 'set should be chainable');

      expect(cObj.get('fill'), 'red', reason: 'fill should be set');
      expect(cObj.get('width'), 99, reason: 'width should be set');
      expect(cObj.get('height'), 88, reason: 'height should be set');
    });

    test('stateProperties', () {
      // TS: `cObj.constructor.stateProperties` (static of the base class)
      expect(BaseFabricObject.stateProperties, isNotNull,
          reason: 'stateProperties should exist');
      expect(BaseFabricObject.stateProperties.isNotEmpty, isTrue,
          reason: 'stateProperties should not be empty');
    });

    test('transform', () {
      final cObj = BaseFabricObject();

      expect(cObj.transform, isA<Function>(),
          reason: 'transform should be a function');
    });

    test('toJSON', () {
      const emptyObjectJSON = '{"type":"FabricObject","version":"$VERSION'
          '","originX":"center","originY":"center","left":0,"top":0,"width":0,"height":0,"fill":"rgb(0,0,0)",'
          '"stroke":null,"strokeWidth":1,"strokeDashArray":null,"strokeLineCap":"butt","strokeDashOffset":0,"strokeLineJoin":"miter","strokeUniform":false,"strokeMiterLimit":4,'
          '"scaleX":1,"scaleY":1,"angle":0,"flipX":false,"flipY":false,"opacity":1,'
          '"shadow":null,"visible":true,"backgroundColor":"","fillRule":"nonzero","paintFirst":"fill","globalCompositeOperation":"source-over",'
          '"skewX":0,"skewY":0}';

      const augmentedJSON = '{"type":"FabricObject","version":"$VERSION'
          '","originX":"center","originY":"center","left":0,"top":0,"width":122,"height":0,"fill":"rgb(0,0,0)",'
          '"stroke":null,"strokeWidth":1,"strokeDashArray":[5,2],"strokeLineCap":"round","strokeDashOffset":0,"strokeLineJoin":"bevel","strokeUniform":false,"strokeMiterLimit":5,'
          '"scaleX":1.3,"scaleY":1,"angle":0,"flipX":false,"flipY":true,"opacity":0.88,'
          '"shadow":null,"visible":true,"backgroundColor":"","fillRule":"nonzero","paintFirst":"fill","globalCompositeOperation":"source-over",'
          '"skewX":0,"skewY":0}';

      final cObj = BaseFabricObject();

      expect(jsonEncode(cObj.toJSON()), emptyObjectJSON,
          reason: 'default object JSON representation');
      // TS `JSON.stringify(cObj)` calls `cObj.toJSON()`.
      expect(
          jsonEncode(cObj,
              toEncodable: (o) => (o as BaseFabricObject).toJSON()),
          emptyObjectJSON,
          reason: 'stringified object should equal JSON representation');

      cObj
        ..set('opacity', 0.88)
        ..set('scaleX', 1.3)
        ..set('width', 122)
        ..set('flipY', true)
        ..set('strokeDashArray', [5, 2])
        ..set('strokeLineCap', 'round')
        ..set('strokeLineJoin', 'bevel')
        ..set('strokeMiterLimit', 5);

      expect(jsonEncode(cObj.toJSON()), augmentedJSON,
          reason: 'augmented object JSON representation');
    });

    test('toObject', () {
      final emptyObjectRepr = <String, dynamic>{
        'version': VERSION,
        'type': 'FabricObject',
        'originX': 'center',
        'originY': 'center',
        'left': 0,
        'top': 0,
        'width': 0,
        'height': 0,
        'fill': 'rgb(0,0,0)',
        'stroke': null,
        'strokeWidth': 1,
        'strokeDashArray': null,
        'strokeLineCap': 'butt',
        'strokeDashOffset': 0,
        'strokeLineJoin': 'miter',
        'strokeMiterLimit': 4,
        'scaleX': 1,
        'scaleY': 1,
        'angle': 0,
        'flipX': false,
        'flipY': false,
        'opacity': 1,
        'shadow': null,
        'visible': true,
        'backgroundColor': '',
        'fillRule': 'nonzero',
        'paintFirst': 'fill',
        'globalCompositeOperation': 'source-over',
        'skewX': 0,
        'skewY': 0,
        'strokeUniform': false,
      };

      final augmentedObjectRepr = <String, dynamic>{
        'version': VERSION,
        'type': 'FabricObject',
        'originX': 'center',
        'originY': 'center',
        'left': 10,
        'top': 20,
        'width': 30,
        'height': 40,
        'fill': 'rgb(0,0,0)',
        'stroke': null,
        'strokeWidth': 1,
        'strokeDashArray': [5, 2],
        'strokeLineCap': 'round',
        'strokeDashOffset': 0,
        'strokeLineJoin': 'bevel',
        'strokeMiterLimit': 5,
        'scaleX': 1,
        'scaleY': 1,
        'angle': 0,
        'flipX': true,
        'flipY': false,
        'opacity': 0.13,
        'shadow': null,
        'visible': true,
        'backgroundColor': '',
        'fillRule': 'nonzero',
        'paintFirst': 'fill',
        'globalCompositeOperation': 'source-over',
        'skewX': 0,
        'skewY': 0,
        'strokeUniform': false,
      };

      final cObj = BaseFabricObject();

      expect(cObj.toObject(), equals(emptyObjectRepr),
          reason: 'should match empty object representation');

      cObj
        ..set('left', 10)
        ..set('top', 20)
        ..set('width', 30)
        ..set('height', 40)
        ..set('flipX', true)
        ..set('opacity', 0.13)
        ..set('strokeDashArray', [5, 2])
        ..set('strokeLineCap', 'round')
        ..set('strokeLineJoin', 'bevel')
        ..set('strokeMiterLimit', 5);

      expect(cObj.toObject(), equals(augmentedObjectRepr),
          reason: 'should match augmented object representation');

      const fractionalValue = 166.66666666666666;
      final testedProperties = 'left top width height'.split(' ');
      const fractionDigitsDefault = 2;

      void testFractionDigits(int fractionDigits, Object expectedValue) {
        config.configure({'NUM_FRACTION_DIGITS': fractionDigits});

        for (final property in testedProperties) {
          cObj.set(property, fractionalValue);
          expect(cObj.toObject()[property], expectedValue,
              reason:
                  'value of $property should have $fractionDigits fractional digits');
        }

        config.configure({'NUM_FRACTION_DIGITS': fractionDigitsDefault});
      }

      testFractionDigits(2, 166.67);
      testFractionDigits(3, 166.667);
      testFractionDigits(0, 167);
    });

    test('toObject without default values', () {
      final emptyObjectRepr = <String, dynamic>{
        'version': VERSION,
        'type': 'FabricObject',
        'top': 0,
        'left': 0,
      };

      final augmentedObjectRepr = <String, dynamic>{
        'version': VERSION,
        'type': 'FabricObject',
        'left': 10,
        'top': 20,
        'width': 30,
        'height': 40,
        'strokeDashArray': [5, 2],
        'strokeLineCap': 'round',
        'strokeLineJoin': 'bevel',
        'strokeMiterLimit': 5,
        'flipX': true,
        'opacity': 0.13,
      };

      final cObj = BaseFabricObject();

      cObj.includeDefaultValues = false;
      expect(cObj.toObject(), equals(emptyObjectRepr),
          reason: 'top and left are always maintained');

      cObj
        ..set('left', 10)
        ..set('top', 20)
        ..set('width', 30)
        ..set('height', 40)
        ..set('flipX', true)
        ..set('opacity', 0.13)
        ..set('strokeDashArray', [5, 2])
        ..set('strokeLineCap', 'round')
        ..set('strokeLineJoin', 'bevel')
        ..set('strokeMiterLimit', 5);

      final toObjectObj = cObj.toObject();
      expect(toObjectObj, equals(augmentedObjectRepr),
          reason: 'non-default values should be present');
      expect(
          identical(toObjectObj['strokeDashArray'],
              augmentedObjectRepr['strokeDashArray']),
          isFalse,
          reason: 'strokeDashArray should be a new array');
      expect(toObjectObj['strokeDashArray'],
          equals(augmentedObjectRepr['strokeDashArray']),
          reason: 'strokeDashArray should equal the original array');
    });

    test('toDatalessObject', () {
      final cObj = BaseFabricObject();

      expect(cObj.toDatalessObject, isA<Function>(),
          reason: 'toDatalessObject should be a function');
      expect(cObj.toDatalessObject(), equals(cObj.toObject()),
          reason: 'toDatalessObject should equal toObject');
    });

    test('toString', () {
      final cObj = BaseFabricObject();

      expect(cObj.toString(), '#<FabricObject>',
          reason: 'toString should return class name');
      expect(Moo().toString(), '#<Moo>',
          reason: 'toString should return custom class name');
    });

    test('render', () {
      final cObj = BaseFabricObject();

      expect(cObj.render, isA<Function>(),
          reason: 'render should be a function');
    });

    test('scale', () {
      final cObj = BaseFabricObject();

      expect(cObj.scale, isA<Function>(), reason: 'scale should be a function');
      expect(cObj.get('scaleX'), 1, reason: 'default scaleX should be 1');
      expect(cObj.get('scaleY'), 1, reason: 'default scaleY should be 1');

      cObj.scale(1.5);

      expect(cObj.get('scaleX'), 1.5, reason: 'scaleX should be updated');
      expect(cObj.get('scaleY'), 1.5, reason: 'scaleY should be updated');
    });

    test('setOpacity', () {
      final cObj = BaseFabricObject();

      expect(cObj.get('opacity'), 1, reason: 'default opacity should be 1');

      cObj.set('opacity', 0.68);

      expect(cObj.get('opacity'), 0.68, reason: 'opacity should be updated');
      expect(identical(cObj.set('opacity', 1), cObj), isTrue,
          reason: 'set should be chainable');
    });

    test('getAngle', () {
      final cObj = BaseFabricObject();

      expect(cObj.get('angle'), 0, reason: 'default angle should be 0');

      cObj.rotate(45);

      expect(cObj.get('angle'), 45,
          reason: 'angle should be 45 after rotation');
    });

    test('rotate what?', () {
      final cObj = BaseFabricObject();

      expect(cObj.get('angle'), 0, reason: 'default angle should be 0');
      expect(identical(cObj.set('angle', 45), cObj), isTrue,
          reason: 'set should be chainable');
      expect(cObj.get('angle'), 45, reason: 'angle should be 45 after setting');
    });

    test('clone', () async {
      final cObj = BaseFabricObject({'left': 123, 'top': 456, 'opacity': 0.66});

      expect(cObj.clone, isA<Function>(), reason: 'clone should be a function');

      final clone = await cObj.clone();

      expect(clone.get('left'), 123, reason: 'clone should have same left');
      expect(clone.get('top'), 456, reason: 'clone should have same top');
      expect(clone.get('opacity'), 0.66,
          reason: 'clone should have same opacity');

      // augmenting clone properties should not affect original instance
      clone
        ..set('left', 12)
        ..set('scaleX', 2.5)
        ..rotate(33);

      expect(cObj.get('left'), 123, reason: 'original left should not change');
      expect(cObj.get('scaleX'), 1,
          reason: 'original scaleX should not change');
      expect(cObj.get('angle'), 0, reason: 'original angle should not change');
    });

    test('cloneAsImage', () {
      final cObj = Rect({
        'width': 100,
        'height': 100,
        'fill': 'red',
        'strokeWidth': 0,
      });

      expect(cObj.cloneAsImage, isA<Function>(),
          reason: 'cloneAsImage should be a function');

      final image = cObj.cloneAsImage(ObjectToCanvasElementOptions());

      expect(image, isNotNull, reason: 'image should exist');
      expect(image, isA<FabricImage>(),
          reason: 'image should be a FabricImage');
      expect(image.width, 100,
          reason: 'the image has same dimension of object');
    });

    test('cloneAsImage with retina scaling enabled', () {
      final cObj = Rect({
        'width': 100,
        'height': 100,
        'fill': 'red',
        'strokeWidth': 0,
      });

      config.configure({'devicePixelRatio': 2});

      final image = cObj.cloneAsImage(
          ObjectToCanvasElementOptions(enableRetinaScaling: true));

      expect(image, isNotNull, reason: 'image should exist');
      expect(image, isA<FabricImage>(),
          reason: 'image should be a FabricImage');
      expect(image.width, 200, reason: 'the image has been scaled by retina');
    });

    test('toCanvasElement', () {
      final cObj = Rect({
        'width': 100,
        'height': 100,
        'fill': 'red',
        'strokeWidth': 0,
        'canvas': canvas,
      });

      expect(cObj.toCanvasElement, isA<Function>(),
          reason: 'toCanvasElement should be a function');

      final canvasEl = cObj.toCanvasElement();

      expect(canvasEl.getContext('2d'), isNotNull,
          reason: 'the element returned is a canvas');
      expect(identical(cObj.canvas, canvas), isTrue,
          reason: 'canvas ref should remain unchanged');
    });

    test('toCanvasElement activeSelection', () {
      final cObj = Rect({
        'width': 100,
        'height': 100,
        'fill': 'red',
        'strokeWidth': 0,
      });

      final cObj2 = Rect({
        'width': 100,
        'height': 100,
        'fill': 'red',
        'strokeWidth': 0,
      });

      canvas.add([cObj, cObj2]);

      final activeSel = ActiveSelection([cObj, cObj2], {'canvas': canvas});

      expect(identical(cObj.canvas, canvas), isTrue,
          reason: 'canvas is the main one step 1');

      activeSel.toCanvasElement();

      expect(identical(cObj.canvas, canvas), isTrue,
          reason: 'canvas is the main one step 2');

      activeSel.removeAll();

      expect(identical(cObj.canvas, canvas), isTrue,
          reason: 'canvas is the main one step 3');
    });

    test('toCanvasElement does not modify oCoords on zoomed canvas', () {
      final cObj = Rect({
        'width': 100,
        'height': 100,
        'fill': 'red',
        'strokeWidth': 0,
      });

      canvas.setZoom(2);
      canvas.add([cObj]);

      final originaloCoords = cObj.oCoords;
      final originalaCoords = cObj.aCoords;

      cObj.toCanvasElement();

      expect(_oCoordsData(cObj.oCoords), equals(_oCoordsData(originaloCoords)),
          reason: 'cObj did not get object coords changed');
      expect(_aCoordsData(cObj.aCoords), equals(_aCoordsData(originalaCoords)),
          reason: 'cObj did not get absolute coords changed');
    });

    test('toDataURL', () {
      final cObj = Rect({
        'width': 100,
        'height': 100,
        'fill': 'red',
        'strokeWidth': 0,
      });

      expect(cObj.toDataURL, isA<Function>(),
          reason: 'toDataURL should be a function');

      final dataURL = cObj.toDataURL();

      expect(dataURL, isA<String>(), reason: 'dataURL should be a string');
      expect(dataURL.substring(0, 21), 'data:image/png;base64',
          reason: 'dataURL should start with PNG data');

      try {
        final jpegDataURL =
            cObj.toDataURL(ObjectToCanvasElementOptions(format: 'jpeg'));
        expect(jpegDataURL.substring(0, 22), 'data:image/jpeg;base64',
            reason: 'JPEG dataURL should start with JPEG data');
      } on TestFailure {
        rethrow;
      } catch (_) {
        // ignore: avoid_print
        print('jpeg toDataURL not supported');
      }
    });

    test('toDataURL and toBlob pass quality 0 to the canvas element', () async {
      final cObj =
          _ToCanvasElementSpyRect({'width': 10, 'height': 10, 'fill': 'red'});
      final canvasEl = cObj.toCanvasElement();
      cObj.mockReturnValue = canvasEl;
      final toDataURLCalls = <List<Object?>>[];
      final toBlobCalls = <List<Object?>>[];
      final el = canvasEl as JSObject;
      el['toDataURL'] = ((JSString type, JSNumber quality) {
        toDataURLCalls.add([type.toDart, quality.toDartDouble]);
        return 'data:,'.toJS;
      }).toJS;
      el['toBlob'] = ((JSFunction callback, JSString type, JSNumber quality) {
        toBlobCalls.add([callback, type.toDart, quality.toDartDouble]);
        callback.callAsFunction(null, null);
      }).toJS;

      cObj.toDataURL(ObjectToCanvasElementOptions(format: 'jpeg', quality: 0));
      await cObj
          .toBlob(ObjectToCanvasElementOptions(format: 'jpeg', quality: 0));

      expect(toDataURLCalls, [
        ['image/jpeg', 0]
      ]);
      expect(toBlobCalls.length, 1);
      expect(toBlobCalls[0][0], isA<JSFunction>());
      expect(toBlobCalls[0].sublist(1), ['image/jpeg', 0]);
    });

    test('toDataURL & reference to canvas', () {
      final cObj = Rect({
        'width': 100,
        'height': 100,
        'fill': 'red',
      });

      canvas.add([cObj]);

      final objCanvas = cObj.canvas;

      cObj.toDataURL();

      expect(identical(objCanvas, cObj.canvas), isTrue,
          reason: 'canvas reference should be maintained');
    });

    test('isType', () {
      final cObj = BaseFabricObject();

      expect(cObj.isType, isA<Function>(),
          reason: 'isType should be a function');
      expect(cObj.isType(['FabricObject']), isTrue,
          reason: 'object is a FabricObject');
      expect(cObj.isType(['object']), isTrue, reason: 'object is an object');
      expect(cObj.isType(['Rect']), isFalse, reason: 'object is not a Rect');

      final rect = Rect();

      expect(rect.isType(['Rect']), isTrue, reason: 'rect is a Rect');
      expect(rect.isType(['rect']), isTrue,
          reason: 'rect is a rect (case insensitive)');
      expect(rect.isType(['Object']), isFalse, reason: 'rect is not an Object');
      expect(rect.isType(['Object', 'Rect']), isTrue,
          reason: 'rect is a Rect or Object');
      expect(rect.isType(['Object', 'Circle']), isFalse,
          reason: 'rect is not a Circle or Object');
    });

    test('toggle', () {
      final object = BaseFabricObject({
        'left': 100,
        'top': 124,
        'width': 210,
        'height': 66,
      });

      expect(object.toggle, isA<Function>(),
          reason: 'toggle should be a function');

      object.set('flipX', false);

      expect(identical(object.toggle('flipX'), object), isTrue,
          reason: 'toggle should be chainable');
      expect(object.get('flipX'), isTrue,
          reason: 'flipX should be toggled to true');

      object.toggle('flipX');

      expect(object.get('flipX'), isFalse,
          reason: 'flipX should be toggled back to false');

      object.set('left', 112.45);
      object.toggle('left');

      expect(object.get('left'), 112.45,
          reason: 'non boolean properties should not be affected');
    });

    test('straighten', () {
      // TS `it.skip`: `straighten` is not part of the object API anymore.
    }, skip: 'it.skip in the TS spec (straighten no longer exists)');

    test('fxStraighten', () {
      // TS `it.skip`: `fxStraighten` is not part of the object API anymore.
    }, skip: 'it.skip in the TS spec (fxStraighten no longer exists)');

    test('observable', () {
      final object = BaseFabricObject({
        'left': 20,
        'top': 30,
        'width': 40,
        'height': 50,
        'angle': 43,
      });

      var fooFired = false;
      var barFired = false;

      final fooDisposer = object.on('foo', (_) {
        fooFired = true;
      });
      final barDisposer = object.on('bar', (_) {
        barFired = true;
      });

      expect(fooDisposer, isA<Function>(), reason: 'should return disposer');
      expect(barDisposer, isA<Function>(), reason: 'should return disposer');

      object.fire('foo');

      expect(fooFired, isTrue, reason: 'foo event should have fired');
      expect(barFired, isFalse, reason: 'bar event should not have fired');

      object.fire('bar');

      expect(fooFired, isTrue, reason: 'foo event should still be fired');
      expect(barFired, isTrue, reason: 'bar event should have fired');

      FabricEvent? firedOptions;

      object.on('baz', (options) {
        firedOptions = options;
      });
      object.fire('baz', {'param1': 'abrakadabra', 'param2': 3.1415});

      expect(firedOptions!['param1'], 'abrakadabra',
          reason: 'param1 should be passed to event handler');
      expect(firedOptions!['param2'], 3.1415,
          reason: 'param2 should be passed to event handler');
    });

    test('object:added', () {
      final object = FabricObject();
      var addedEventFired = false;

      object.on('added', (opt) {
        addedEventFired = true;
        expect(identical(opt.target, canvas), isTrue,
            reason: 'target should equal to canvas');
      });

      canvas.add([object]);

      expect(addedEventFired, isTrue, reason: 'added event should have fired');
    });

    test('canvas reference', () {
      final object = FabricObject();
      final object2 = FabricObject();

      canvas.add([object]);
      canvas.insertAt(0, [object2]);

      expect(identical(object.canvas, canvas), isTrue,
          reason: 'object.canvas should reference canvas');
      expect(identical(object2.canvas, canvas), isTrue,
          reason: 'object2.canvas should reference canvas');
    });

    test('object:removed', () {
      final object = FabricObject();
      var removedEventFired = false;

      canvas.add([object]);

      object.on('removed', (opt) {
        removedEventFired = true;
        expect(identical(opt.target, canvas), isTrue,
            reason: 'target should equal to canvas');
        expect(object.canvas, isNull,
            reason: 'canvas should not be referenced');
      });

      canvas.remove([object]);

      expect(removedEventFired, isTrue,
          reason: 'removed event should have fired');
    });

    test('getTotalObjectScaling with zoom', () {
      final object = FabricObject({'scaleX': 3, 'scaleY': 2});

      canvas.setZoom(3);
      canvas.add([object]);

      final objectScale = object.getTotalObjectScaling();

      expect(objectScale, isA<Point>(),
          reason: 'objectScale should be a Point');
      expect(objectScale, equalsPoint(object.scaleX * 3, object.scaleY * 3),
          reason: 'objectScale should include zoom factor');
    });

    test('getTotalObjectScaling with retina', () {
      final object = FabricObject({'scaleX': 3, 'scaleY': 2});

      canvas.enableRetinaScaling = true;
      config.configure({'devicePixelRatio': 4});
      canvas.add([object]);

      final objectScale = object.getTotalObjectScaling();

      expect(objectScale, isA<Point>(),
          reason: 'objectScale should be a Point');
      expect(objectScale, equalsPoint(object.scaleX * 4, object.scaleY * 4),
          reason: 'objectScale should include devicePixelRatio');
    });

    test('getObjectScaling', () {
      final object = BaseFabricObject({'scaleX': 3, 'scaleY': 2});

      final objectScale = object.getObjectScaling();

      expect(objectScale, isA<Point>(),
          reason: 'objectScale should be a Point');
      expect(objectScale, equalsPoint(object.scaleX, object.scaleY),
          reason: 'objectScale should match object scale');
    });

    test('getObjectScaling in group', () {
      final object = BaseFabricObject({'scaleX': 3, 'scaleY': 2});
      final group = Group();

      group.scaleX = 2;
      group.scaleY = 2;
      object.group = group;

      final objectScale = object.getObjectScaling();

      expect(objectScale, isA<Point>(),
          reason: 'objectScale should be a Point');
      expect(
          objectScale,
          equalsPoint(
              object.scaleX * group.scaleX, object.scaleY * group.scaleY),
          reason: 'objectScale should include group scale');
    });

    test('getObjectScaling in group with object rotated', () {
      final object = BaseFabricObject({'scaleX': 3, 'scaleY': 2, 'angle': 45});
      final group = Group();

      group.scaleX = 2;
      group.scaleY = 3;
      object.group = group;

      final objectScale = object.getObjectScaling();

      expect(
          Point(jsRound(objectScale.x * 1000) / 1000,
              jsRound(objectScale.y * 1000) / 1000),
          equalsPoint(7.649, 4.707),
          reason: 'objectScale should include rotation effects');
    });

    test('dirty flag on set property', () {
      final object = BaseFabricObject({'scaleX': 3, 'scaleY': 2});
      final originalCacheProps = BaseFabricObject.cacheProperties;

      BaseFabricObject.cacheProperties = ['propA', 'propB'];
      object.dirty = false;

      expect(object.dirty, isFalse,
          reason: 'object starts with dirty flag disabled');

      object.set('propC', '3');

      expect(object.dirty, isFalse,
          reason:
              'after setting a property out of cache, dirty flag is still false');

      object.set('propA', '2');

      expect(object.dirty, isTrue,
          reason: 'after setting a property from cache, dirty flag is true');

      BaseFabricObject.cacheProperties = originalCacheProps;
    });

    test('_createCacheCanvas sets object as dirty', () {
      final object = BaseFabricObject({
        'scaleX': 3,
        'scaleY': 2,
        'width': 1,
        'height': 2,
      });

      expect(object.dirty, isTrue, reason: 'object is dirty after creation');

      object.dirty = false;

      expect(object.dirty, isFalse,
          reason: 'object is not dirty after specifying it');

      object.$createCacheCanvas();

      expect(object.dirty, isTrue,
          reason: 'object is dirty again if cache gets created');
    });

    test('isCacheDirty', () {
      final object = BaseFabricObject({
        'scaleX': 3,
        'scaleY': 2,
        'width': 1,
        'height': 2,
      });

      expect(object.dirty, isTrue, reason: 'object is dirty after creation');

      final originalCacheProps = BaseFabricObject.cacheProperties;

      BaseFabricObject.cacheProperties = ['propA', 'propB'];
      object.dirty = false;

      expect(object.isCacheDirty(), isFalse,
          reason: 'object is not dirty if dirty flag is false');

      object.dirty = true;

      expect(object.isCacheDirty(), isTrue,
          reason: 'object is dirty if dirty flag is true');

      BaseFabricObject.cacheProperties = originalCacheProps;
    });

    test(
        '_getCacheCanvasDimensions returns dimensions and zoom for cache canvas',
        () {
      final object =
          BaseFabricObject({'width': 10, 'height': 10, 'strokeWidth': 0});

      final dims = object.$getCacheCanvasDimensions();

      _expectDims(
          dims,
          {'width': 12, 'height': 12, 'zoomX': 1, 'zoomY': 1, 'x': 10, 'y': 10},
          'if no scaling is applied cache is as big as object');

      object.strokeWidth = 2;

      final dimsWithStroke = object.$getCacheCanvasDimensions();

      _expectDims(
          dimsWithStroke,
          {'width': 14, 'height': 14, 'zoomX': 1, 'zoomY': 1, 'x': 12, 'y': 12},
          'cache contains the stroke');

      object.scaleX = 2;
      object.scaleY = 3;

      final dimsWithScale = object.$getCacheCanvasDimensions();

      _expectDims(
          dimsWithScale,
          {'width': 26, 'height': 38, 'zoomX': 2, 'zoomY': 3, 'x': 24, 'y': 36},
          'cache is as big as the scaled object');
    });

    test('_getCacheCanvasDimensions and strokeUniform', () {
      final object =
          BaseFabricObject({'width': 10, 'height': 10, 'strokeWidth': 2});

      final dims = object.$getCacheCanvasDimensions();

      _expectDims(
          dims,
          {'width': 14, 'height': 14, 'zoomX': 1, 'zoomY': 1, 'x': 12, 'y': 12},
          'if no scaling is applied cache is as big as object + strokeWidth');

      object.strokeUniform = true;

      final dimsWithUniform = object.$getCacheCanvasDimensions();

      _expectDims(
          dimsWithUniform,
          {'width': 14, 'height': 14, 'zoomX': 1, 'zoomY': 1, 'x': 12, 'y': 12},
          'if no scaling is applied strokeUniform makes no difference');

      object.scaleX = 2;
      object.scaleY = 3;

      final dimsWithScale = object.$getCacheCanvasDimensions();

      _expectDims(
          dimsWithScale,
          {'width': 24, 'height': 34, 'zoomX': 2, 'zoomY': 3, 'x': 22, 'y': 32},
          'cache is as big as the scaled object');
    });

    test('_updateCacheCanvas check if cache canvas should be updated', () {
      config.configure({
        'perfLimitSizeTotal': 10000,
        'maxCacheSideLimit': 4096,
        'minCacheSideLimit': 1,
      });

      final object =
          BaseFabricObject({'width': 10, 'height': 10, 'strokeWidth': 0});

      object.$createCacheCanvas();

      expect(object.$updateCacheCanvas(), isFalse,
          reason: 'second execution of cache canvas return false');

      object.scaleX = 2;

      expect(object.$updateCacheCanvas(), isTrue,
          reason: 'if scale change, it returns true');
      expect(object.zoomX, 2, reason: 'current scale level is saved');

      object.width = 2;

      expect(object.$updateCacheCanvas(), isTrue,
          reason: 'if dimension change, it returns true');

      object.strokeWidth = 2;

      expect(object.$updateCacheCanvas(), isTrue,
          reason: 'if strokeWidth change, it returns true');
    });

    test('_limitCacheSize limit min to 256', () {
      config.configure({
        'perfLimitSizeTotal': 50000,
        'maxCacheSideLimit': 4096,
        'minCacheSideLimit': 256,
      });

      final object = BaseFabricObject({
        'width': 200,
        'height': 200,
        'strokeWidth': 0,
      });
      final dims = object.$getCacheCanvasDimensions();
      final zoomX = dims.zoomX;
      final zoomY = dims.zoomY;

      final limitedDims = object.$limitCacheSize(dims);

      expect(identical(dims, limitedDims), isTrue, reason: 'object is mutated');
      expect(dims.width, 256,
          reason: 'width gets minimum to the cacheSideLimit');
      expect(dims.height, 256,
          reason: 'height gets minimum to the cacheSideLimit');
      expect(zoomX, dims.zoomX, reason: 'zoom factor X does not need a change');
      expect(zoomY, dims.zoomY, reason: 'zoom factor Y does not need a change');
    });

    test('_limitCacheSize does not limit if not necessary', () {
      config.configure({
        'perfLimitSizeTotal': 1000000,
        'maxCacheSideLimit': 4096,
        'minCacheSideLimit': 256,
      });

      final object = BaseFabricObject({
        'width': 400,
        'height': 400,
        'strokeWidth': 0,
      });
      final dims = object.$getCacheCanvasDimensions();
      final zoomX = dims.zoomX;
      final zoomY = dims.zoomY;

      final limitedDims = object.$limitCacheSize(dims);

      expect(identical(dims, limitedDims), isTrue, reason: 'object is mutated');
      expect(dims.width, 402, reason: 'width is in the middle of limits');
      expect(dims.height, 402, reason: 'height is in the middle of limits');
      expect(zoomX, dims.zoomX, reason: 'zoom factor X does not need a change');
      expect(zoomY, dims.zoomY, reason: 'zoom factor Y does not need a change');
    });

    test('_limitCacheSize does cap up minCacheSideLimit', () {
      config.configure({
        'perfLimitSizeTotal': 10000,
        'maxCacheSideLimit': 4096,
        'minCacheSideLimit': 256,
      });

      final object = BaseFabricObject({
        'width': 400,
        'height': 400,
        'strokeWidth': 0,
      });
      final dims = object.$getCacheCanvasDimensions();
      final width = dims.width;
      final height = dims.height;
      final zoomX = dims.zoomX;
      final zoomY = dims.zoomY;

      final limitedDims = object.$limitCacheSize(dims);

      expect(identical(dims, limitedDims), isTrue, reason: 'object is mutated');
      expect(dims.width, 256, reason: 'width is capped to min');
      expect(dims.height, 256, reason: 'height is capped to min');
      expect((zoomX * dims.width) / width, dims.zoomX,
          reason: 'zoom factor X gets updated to represent the shrink');
      expect((zoomY * dims.height) / height, dims.zoomY,
          reason: 'zoom factor Y gets updated to represent the shrink');
    });

    test('_limitCacheSize does cap up if necessary', () {
      config.configure({
        'perfLimitSizeTotal': 1000000,
        'maxCacheSideLimit': 4096,
        'minCacheSideLimit': 256,
      });

      final object = BaseFabricObject({
        'width': 2046,
        'height': 2046,
        'strokeWidth': 0,
      });
      final dims = object.$getCacheCanvasDimensions();
      final width = dims.width;
      final height = dims.height;
      final zoomX = dims.zoomX;
      final zoomY = dims.zoomY;

      final limitedDims = object.$limitCacheSize(dims);

      expect(identical(dims, limitedDims), isTrue, reason: 'object is mutated');
      expect(dims.width, 1000,
          reason: 'width is capped to max allowed by area');
      expect(dims.height, 1000,
          reason: 'height is capped to max allowed by area');
      expect((zoomX * dims.width) / width, dims.zoomX,
          reason: 'zoom factor X gets updated to represent the shrink');
      expect((zoomY * dims.height) / height, dims.zoomY,
          reason: 'zoom factor Y gets updated to represent the shrink');
    });

    test('_limitCacheSize does cap up if necessary to maxCacheSideLimit', () {
      config.configure({
        'perfLimitSizeTotal': 100000000,
        'maxCacheSideLimit': 4096,
        'minCacheSideLimit': 256,
      });

      final object = BaseFabricObject({
        'width': 8192,
        'height': 8192,
        'strokeWidth': 0,
      });
      final dims = object.$getCacheCanvasDimensions();
      final zoomX = dims.zoomX;
      final zoomY = dims.zoomY;

      final limitedDims = object.$limitCacheSize(dims);

      expect(identical(dims, limitedDims), isTrue, reason: 'object is mutated');
      expect(dims.width, config.maxCacheSideLimit,
          reason: 'width is capped to max allowed by fabric');
      expect(dims.height, config.maxCacheSideLimit,
          reason: 'height is capped to max allowed by fabric');
      expect(dims.zoomX, (zoomX * 4096) / 8194,
          reason: 'zoom factor X gets updated to represent the shrink');
      expect(dims.zoomY, (zoomY * 4096) / 8194,
          reason: 'zoom factor Y gets updated to represent the shrink');
    });

    test(
        '_limitCacheSize does cap up if necessary to maxCacheSideLimit, different AR',
        () {
      config.configure({
        'perfLimitSizeTotal': 100000000,
        'maxCacheSideLimit': 4096,
        'minCacheSideLimit': 256,
      });

      final object = BaseFabricObject({
        'width': 16384,
        'height': 8192,
        'strokeWidth': 0,
      });
      final dims = object.$getCacheCanvasDimensions();
      final width = dims.width;
      final height = dims.height;
      final zoomX = dims.zoomX;
      final zoomY = dims.zoomY;

      final limitedDims = object.$limitCacheSize(dims);

      expect(identical(dims, limitedDims), isTrue, reason: 'object is mutated');
      expect(dims.width, config.maxCacheSideLimit,
          reason: 'width is capped to max allowed by fabric');
      expect(dims.height, config.maxCacheSideLimit,
          reason: 'height is capped to max allowed by fabric');
      expect(dims.zoomX, (zoomX * config.maxCacheSideLimit) / width,
          reason: 'zoom factor X gets updated to represent the shrink');
      expect(dims.zoomY, (zoomY * config.maxCacheSideLimit) / height,
          reason: 'zoom factor Y gets updated to represent the shrink');
    });

    test('_setShadow', () {
      final canvas = StaticCanvas(null, {
        'enableRetinaScaling': false,
        'width': 600,
        'height': 600,
      });
      final context = canvas.contextContainer!;
      final object = BaseFabricObject({'scaleX': 1, 'scaleY': 1});
      final group = Group();

      group.scaleX = 2;
      group.scaleY = 2;

      object.shadow = Shadow({
        'color': 'red',
        'blur': 10,
        'offsetX': 5,
        'offsetY': 15,
      });

      object.$setShadow(context);

      expect(context.shadowOffsetX, object.shadow!.offsetX,
          reason: 'shadow offsetX is set');
      expect(context.shadowOffsetY, object.shadow!.offsetY,
          reason: 'shadow offsetY is set');
      expect(context.shadowBlur, object.shadow!.blur,
          reason: 'shadow blur is set');

      config.configure({'browserShadowBlurConstant': 1.5});

      object.$setShadow(context);

      expect(context.shadowOffsetX, object.shadow!.offsetX,
          reason: 'shadow offsetX is unchanged with browserConstant');
      expect(context.shadowOffsetY, object.shadow!.offsetY,
          reason: 'shadow offsetY is unchanged with browserConstant');
      expect(context.shadowBlur, object.shadow!.blur * 1.5,
          reason: 'shadow blur is affected with browserConstant');

      config.configure({'browserShadowBlurConstant': 1});

      object.scaleX = 2;
      object.scaleY = 3;

      object.$setShadow(context);

      expect(context.shadowOffsetX, object.shadow!.offsetX * object.scaleX,
          reason: 'shadow offsetX is affected by scaleX');
      expect(context.shadowOffsetY, object.shadow!.offsetY * object.scaleY,
          reason: 'shadow offsetY is affected by scaleY');
      expect(context.shadowBlur,
          (object.shadow!.blur * (object.scaleX + object.scaleY)) / 2,
          reason: 'shadow blur is affected by scaleY and scaleX');

      object.group = group;

      object.$setShadow(context);

      expect(context.shadowOffsetX,
          object.shadow!.offsetX * object.scaleX * group.scaleX,
          reason: 'shadow offsetX is affected by scaleX and group.scaleX');
      expect(context.shadowOffsetY,
          object.shadow!.offsetY * object.scaleY * group.scaleY,
          reason: 'shadow offsetX is affected by scaleX and group.scaleX');
      expect(
          context.shadowBlur,
          (object.shadow!.blur *
                  (object.scaleX * group.scaleX +
                      object.scaleY * group.scaleY)) /
              2,
          reason: 'shadow blur is affected by scales');
    });

    test('willDrawShadow', () {
      // TS: mock shadow `{ offsetX: 0, offsetY: 0 }` (a plain object becomes a
      // Shadow instance through `_set('shadow')`).
      final object = BaseFabricObject({
        'shadow': {'offsetX': 0, 'offsetY': 0}
      });

      expect(object.willDrawShadow(), isFalse,
          reason: 'object will not drawShadow');

      object.shadow!.offsetX = 1;

      expect(object.willDrawShadow(), isTrue, reason: 'object will drawShadow');
    });

    test('_set change a property', () {
      final object = BaseFabricObject({'fill': 'blue'});

      object.$set('fill', 'red');

      expect(object.fill, 'red', reason: 'property changed');
    });

    test('_set can rise the dirty flag', () {
      final object = BaseFabricObject({'fill': 'blue'});

      object.dirty = false;
      object.$set('fill', 'red');

      expect(object.dirty, isTrue, reason: 'dirty is raised');
    });

    test('_set rise dirty flag only if value changed', () {
      final object = BaseFabricObject({'fill': 'blue'});

      object.dirty = false;
      object.$set('fill', 'blue');

      expect(object.dirty, isFalse, reason: 'dirty is not raised');
    });

    test('isNotVisible', () {
      final object =
          BaseFabricObject({'fill': 'blue', 'width': 100, 'height': 100});

      expect(object.isNotVisible(), isFalse,
          reason: 'object is default visible');

      final objectWithStroke = BaseFabricObject({
        'fill': 'blue',
        'width': 0,
        'height': 0,
        'strokeWidth': 1,
      });

      expect(objectWithStroke.isNotVisible(), isFalse,
          reason:
              'object is visible with width and height equal 0, but strokeWidth 1');

      final transparentObject =
          BaseFabricObject({'opacity': 0, 'fill': 'blue'});

      expect(transparentObject.isNotVisible(), isTrue,
          reason: 'object is not visible with opacity 0');

      final invisibleObject =
          BaseFabricObject({'fill': 'blue', 'visible': false});

      expect(invisibleObject.isNotVisible(), isTrue,
          reason: 'object is not visible with visible false');

      final zeroSizeObject = BaseFabricObject({
        'fill': 'blue',
        'width': 0,
        'height': 0,
        'strokeWidth': 0,
      });

      expect(zeroSizeObject.isNotVisible(), isTrue,
          reason: 'object is not visible with also strokeWidth equal 0');
    });

    test('shouldCache', () {
      final object = _NeedsCacheObject();

      object.objectCaching = false;

      expect(object.shouldCache(), isFalse,
          reason: 'if objectCaching is false, object should not cache');

      object.objectCaching = true;

      expect(object.shouldCache(), isTrue,
          reason: 'if objectCaching is true, object should cache');

      object.objectCaching = false;
      object.needsItsOwnCacheOverride = () => true;

      expect(object.shouldCache(), isTrue,
          reason:
              'if objectCaching is false, but we have a clipPath, shouldCache returns true');

      object.needsItsOwnCacheOverride = () => false;

      object.objectCaching = true;
      object.parent = _MockParent(true);

      expect(object.shouldCache(), isFalse,
          reason:
              'if objectCaching is true, but we are in a group, shouldCache returns false');

      object.objectCaching = true;
      object.parent = _MockParent(false);

      expect(object.shouldCache(), isTrue,
          reason:
              'if objectCaching is true, but we are in a not cached group, shouldCache returns true');

      object.objectCaching = false;
      object.parent = _MockParent(false);

      expect(object.shouldCache(), isFalse,
          reason:
              'if objectCaching is false, but we are in a not cached group, shouldCache returns false');

      object.objectCaching = false;
      object.parent = _MockParent(true);

      expect(object.shouldCache(), isFalse,
          reason:
              'if objectCaching is false, but we are in a cached group, shouldCache returns false');

      object.needsItsOwnCacheOverride = () => true;

      object.objectCaching = false;
      object.parent = _MockParent(true);

      expect(object.shouldCache(), isTrue,
          reason:
              'if objectCaching is false, but we have a clipPath, group cached, we cache anyway');

      object.objectCaching = false;
      object.parent = _MockParent(false);

      expect(object.shouldCache(), isTrue,
          reason:
              'if objectCaching is false, but we have a clipPath, group not cached, we cache anyway');
    });

    test('hasStroke', () {
      final object = BaseFabricObject({
        'fill': 'blue',
        'width': 100,
        'height': 100,
        'strokeWidth': 3,
        'stroke': 'black',
      });

      expect(object.hasStroke(), isTrue,
          reason:
              'if strokeWidth is present and stroke is black hasStroke is true');

      object.stroke = '';

      expect(object.hasStroke(), isFalse,
          reason:
              'if strokeWidth is present and stroke is empty string hasStroke is false');

      object.stroke = 'transparent';

      expect(object.hasStroke(), isFalse,
          reason:
              'if strokeWidth is present and stroke is transparent hasStroke is false');

      object.stroke = 'black';
      object.strokeWidth = 0;

      expect(object.hasStroke(), isFalse,
          reason:
              'if strokeWidth is 0 and stroke is a color hasStroke is false');
    });

    test('hasFill', () {
      final object =
          BaseFabricObject({'fill': 'blue', 'width': 100, 'height': 100});

      expect(object.hasFill(), isTrue,
          reason: 'with a color that is not transparent, hasFill is true');

      object.fill = '';

      expect(object.hasFill(), isFalse,
          reason: 'without a color, hasFill is false');

      object.fill = 'transparent';

      expect(object.hasFill(), isFalse,
          reason: 'with a color that is transparent, hasFill is false');
    });

    test('dispose', () {
      final object =
          _OffSpyObject({'fill': 'blue', 'width': 100, 'height': 100});
      var off = false;

      object.offOverride = () {
        off = true;
      };

      object.canvas = canvas;

      expect(object.dispose, isA<Function>(),
          reason: 'dispose should be a function');

      object.animate({'fill': 'red'});

      int findAnimationsByTarget(BaseFabricObject target) =>
          runningAnimations.where((a) => identical(a.target, target)).length;

      expect(findAnimationsByTarget(object), 1,
          reason: 'runningAnimations should include the animation');

      object.dispose();

      expect(findAnimationsByTarget(object), 0,
          reason: 'runningAnimations should be empty after dispose');
      expect(object.canvas, isNull, reason: 'canvas should be cleared');
      expect(off, isTrue, reason: 'events should be unsubscribed');
    });
  });
}
