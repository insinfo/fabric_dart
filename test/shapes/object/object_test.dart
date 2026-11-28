// Port of fabric.js `src/shapes/Object/Object.spec.ts` (and parts of
// `StackedObject.spec.ts`): tests that only need the object model
// (no rendering, no canvas).
@TestOn('browser')
library;

import 'package:fabric_dart/src/config.dart';
import 'package:fabric_dart/src/constants.dart' show VERSION;
import 'package:fabric_dart/src/shadow.dart';
import 'package:fabric_dart/src/shapes/group.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:fabric_dart/src/shapes/object/object.dart';
import 'package:fabric_dart/src/shapes/rect.dart';
import 'package:test/test.dart';

class Moo extends FabricObject {
  static const String classType = 'Moo';
  @override
  String get constructorType => classType;
}

Map<String, dynamic> _emptyObjectRepr() => <String, dynamic>{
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

void _augment(FabricObject cObj) {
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
}

void main() {
  group('Object', () {
    test('tests constructor & properties', () {
      final cObj = FabricObject();
      expect(cObj, isA<FabricObject>());
      expect(cObj.constructorType, 'FabricObject');
      expect(FabricObject.classType, 'FabricObject');
      expect(cObj.includeDefaultValues, isTrue);
      expect(cObj.objectCaching, isTrue);
      expect(cObj.type, 'object');
      expect(cObj.controls, isNotEmpty);
    });

    test('rotate with centered rotation', () {
      final fObj = FabricObject({
        'originX': 'left',
        'centeredRotation': true,
        'width': 10,
        'height': 10,
        'strokeWidth': 0,
      });
      expect(fObj.angle, 0);
      expect(fObj.top, 0);
      expect(fObj.left, 0);
      fObj.rotate(180);
      expect(fObj.angle, 180);
      expect(fObj.top, closeTo(0, 1e-12));
      expect(fObj.left, closeTo(10, 1e-12));
    });

    test('rotate with origin rotation', () {
      final fObj = FabricObject({
        'centeredRotation': false,
        'width': 10,
        'height': 10,
        'strokeWidth': 0,
      });
      fObj.rotate(180);
      expect(fObj.angle, 180);
      expect(fObj.top, 0);
      expect(fObj.left, 0);
    });

    test('rotate with centered rotation but origin set to center', () {
      final fObj = FabricObject({
        'centeredRotation': true,
        'originX': 'center',
        'originY': 'center',
        'width': 10,
        'height': 10,
        'strokeWidth': 0,
      });
      fObj.rotate(180);
      expect(fObj.angle, 180);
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
        rect.set('dirty', true);
        expect(group.dirty, isTrue);
      });
      test('when dirty is false it does not bubble', () {
        final rect = Rect({'width': 100, 'height': 100});
        final group = Group([rect]);
        group.dirty = true;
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

    test('get', () {
      final cObj = FabricObject({
        'left': 11,
        'top': 22,
        'width': 50,
        'height': 60,
        'opacity': 0.7,
      });
      expect(cObj.get('left'), 11);
      expect(cObj.get('top'), 22);
      expect(cObj.get('width'), 50);
      expect(cObj.get('height'), 60);
      expect(cObj.get('opacity'), 0.7);
    });

    test('set', () {
      final cObj = FabricObject({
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
      expect(cObj.get('left'), 12);
      expect(cObj.get('top'), 23);
      expect(cObj.get('width'), 51);
      expect(cObj.get('height'), 61);
      expect(cObj.get('opacity'), 0.5);
      expect(identical(cObj.set('opacity', 0.5), cObj), isTrue);
    });

    test('set with object of prop/values', () {
      final cObj = FabricObject({});
      expect(
          identical(
              cObj.set({'width': 99, 'height': 88, 'fill': 'red'}), cObj),
          isTrue);
      expect(cObj.get('fill'), 'red');
      expect(cObj.get('width'), 99);
      expect(cObj.get('height'), 88);
    });

    test('custom properties are stored', () {
      final cObj = FabricObject({'id': 'abc'});
      expect(cObj.get('id'), 'abc');
      expect(cObj.toObject(['id'])['id'], 'abc');
    });

    test('stateProperties', () {
      expect(FabricObject.stateProperties, isNotEmpty);
    });

    test('toJSON', () {
      final cObj = FabricObject();
      expect(cObj.toJSON(), equals(_emptyObjectRepr()));
      cObj
        ..set('opacity', 0.88)
        ..set('scaleX', 1.3)
        ..set('width', 122)
        ..set('flipY', true)
        ..set('strokeDashArray', [5, 2])
        ..set('strokeLineCap', 'round')
        ..set('strokeLineJoin', 'bevel')
        ..set('strokeMiterLimit', 5);
      expect(
          cObj.toJSON(),
          equals(<String, dynamic>{
            ..._emptyObjectRepr(),
            'width': 122,
            'strokeDashArray': [5, 2],
            'strokeLineCap': 'round',
            'strokeLineJoin': 'bevel',
            'strokeMiterLimit': 5,
            'scaleX': 1.3,
            'flipY': true,
            'opacity': 0.88,
          }));
      // key order matches fabric.js JSON
      expect(cObj.toJSON().keys.take(4).toList(),
          ['type', 'version', 'originX', 'originY']);
    });

    test('toObject', () {
      final cObj = FabricObject();
      expect(cObj.toObject(), equals(_emptyObjectRepr()));
      _augment(cObj);
      expect(
          cObj.toObject(),
          equals(<String, dynamic>{
            ..._emptyObjectRepr(),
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
          }));

      const fractionalValue = 166.66666666666666;
      final testedProperties = 'left top width height'.split(' ');
      void testFractionDigits(int fractionDigits, num expectedValue) {
        config.configure({'NUM_FRACTION_DIGITS': fractionDigits});
        for (final property in testedProperties) {
          cObj.set(property, fractionalValue);
          expect(cObj.toObject()[property], expectedValue,
              reason: '$property with $fractionDigits digits');
        }
        config.configure({'NUM_FRACTION_DIGITS': 2});
      }

      testFractionDigits(2, 166.67);
      testFractionDigits(3, 166.667);
      testFractionDigits(0, 167);
      config.configure({'NUM_FRACTION_DIGITS': 4});
    });

    test('toObject without default values', () {
      final cObj = FabricObject();
      cObj.includeDefaultValues = false;
      expect(
          cObj.toObject(),
          equals(<String, dynamic>{
            'version': VERSION,
            'type': 'FabricObject',
            'top': 0,
            'left': 0,
          }));
      _augment(cObj);
      final toObjectObj = cObj.toObject();
      expect(
          toObjectObj,
          equals(<String, dynamic>{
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
          }));
      expect(identical(toObjectObj['strokeDashArray'], cObj.strokeDashArray),
          isFalse);
    });

    test('toDatalessObject', () {
      final cObj = FabricObject();
      expect(cObj.toDatalessObject(), equals(cObj.toObject()));
    });

    test('toString', () {
      expect(FabricObject().toString(), '#<FabricObject>');
      expect(Moo().toString(), '#<Moo>');
    });

    test('scale', () {
      final cObj = FabricObject();
      expect(cObj.get('scaleX'), 1);
      expect(cObj.get('scaleY'), 1);
      cObj.scale(1.5);
      expect(cObj.get('scaleX'), 1.5);
      expect(cObj.get('scaleY'), 1.5);
    });

    test('getAngle / rotate', () {
      final cObj = FabricObject();
      expect(cObj.get('angle'), 0);
      cObj.rotate(45);
      expect(cObj.get('angle'), 45);
      expect(identical(cObj.set('angle', 45), cObj), isTrue);
    });

    test('clone', () async {
      final cObj = FabricObject({'left': 123, 'top': 456, 'opacity': 0.66});
      final clone = await cObj.clone();
      expect(clone, isA<FabricObject>());
      expect(clone.get('left'), 123);
      expect(clone.get('top'), 456);
      expect(clone.get('opacity'), 0.66);
      clone
        ..set('left', 12)
        ..set('scaleX', 2.5)
        ..rotate(33);
      expect(cObj.get('left'), 123);
      expect(cObj.get('scaleX'), 1);
      expect(cObj.get('angle'), 0);
    });

    test('fromObject', () async {
      final obj = await FabricObject.fromObject(
          {'type': 'FabricObject', 'left': 5, 'width': 20, 'fill': 'red'});
      expect(obj.left, 5);
      expect(obj.width, 20);
      expect(obj.fill, 'red');
    });

    test('isType', () {
      final cObj = FabricObject();
      expect(cObj.isType(['FabricObject']), isTrue);
      expect(cObj.isType(['object']), isTrue);
      expect(cObj.isType(['Rect']), isFalse);
      final rect = Rect();
      expect(rect.isType(['Rect']), isTrue);
      expect(rect.isType(['rect']), isTrue);
      expect(rect.isType(['Object']), isFalse);
      expect(rect.isType(['Object', 'Rect']), isTrue);
      expect(rect.isType(['Object', 'Circle']), isFalse);
    });

    test('toggle', () {
      final object = FabricObject(
          {'left': 100, 'top': 124, 'width': 210, 'height': 66});
      object.set('flipX', false);
      expect(identical(object.toggle('flipX'), object), isTrue);
      expect(object.get('flipX'), isTrue);
      object.toggle('flipX');
      expect(object.get('flipX'), isFalse);
      object.set('left', 112.45);
      object.toggle('left');
      expect(object.get('left'), 112.45);
    });

    test('observable', () {
      final object = FabricObject(
          {'left': 10, 'top': 124, 'width': 210, 'height': 66});
      var fooFired = false, barFired = false;
      object.on('foo', (_) => fooFired = true);
      object.on('bar', (_) => barFired = true);
      object.fire('foo');
      expect(fooFired, isTrue);
      expect(barFired, isFalse);
      object.fire('bar');
      expect(barFired, isTrue);
    });

    test('dirty flag on set property', () {
      final object = FabricObject({'scaleX': 3, 'scaleY': 2});
      final originalCacheProps = FabricObject.cacheProperties;
      FabricObject.cacheProperties = ['propA', 'propB'];
      object.dirty = false;
      object.set('propC', '3');
      expect(object.dirty, isFalse);
      object.set('propA', '2');
      expect(object.dirty, isTrue);
      FabricObject.cacheProperties = originalCacheProps;
    });

    test('_createCacheCanvas sets object as dirty', () {
      final object =
          FabricObject({'scaleX': 3, 'scaleY': 2, 'width': 1, 'height': 2});
      expect(object.dirty, isTrue);
      object.dirty = false;
      object.$createCacheCanvas();
      expect(object.dirty, isTrue);
    });

    test('isCacheDirty', () {
      final object =
          FabricObject({'scaleX': 3, 'scaleY': 2, 'width': 1, 'height': 2});
      expect(object.dirty, isTrue);
      object.dirty = false;
      expect(object.isCacheDirty(), isFalse);
      object.dirty = true;
      expect(object.isCacheDirty(), isTrue);
    });

    test('_getCacheCanvasDimensions', () {
      final object =
          FabricObject({'width': 10, 'height': 10, 'strokeWidth': 0});
      var dims = object.$getCacheCanvasDimensions();
      expect([dims.width, dims.height, dims.zoomX, dims.zoomY, dims.x, dims.y],
          [12, 12, 1, 1, 10, 10]);
      object.strokeWidth = 2;
      dims = object.$getCacheCanvasDimensions();
      expect([dims.width, dims.height, dims.zoomX, dims.zoomY, dims.x, dims.y],
          [14, 14, 1, 1, 12, 12]);
      object.scaleX = 2;
      dims = object.$getCacheCanvasDimensions();
      expect([dims.width, dims.height, dims.zoomX, dims.zoomY, dims.x, dims.y],
          [26, 14, 2, 1, 24, 12]);
    });

    test('_set change a property', () {
      final object = FabricObject({'fill': 'blue'});
      object.$set('fill', 'red');
      expect(object.fill, 'red');
    });

    test('_set can rise the dirty flag', () {
      final object = FabricObject({'fill': 'blue'});
      object.dirty = false;
      object.$set('fill', 'red');
      expect(object.dirty, isTrue);
    });

    test('_set rise dirty flag only if value changed', () {
      final object = FabricObject({'fill': 'blue'});
      object.dirty = false;
      object.$set('fill', 'blue');
      expect(object.dirty, isFalse);
    });

    test('_set shadow from options creates a Shadow', () {
      final object = FabricObject({
        'shadow': {'color': 'red', 'offsetX': 2}
      });
      expect(object.shadow, isA<Shadow>());
      expect(object.shadow!.offsetX, 2);
      expect(object.willDrawShadow(), isTrue);
    });

    test('isNotVisible', () {
      expect(
          FabricObject({'fill': 'blue', 'width': 100, 'height': 100})
              .isNotVisible(),
          isFalse);
      expect(
          FabricObject(
                  {'fill': 'blue', 'width': 0, 'height': 0, 'strokeWidth': 1})
              .isNotVisible(),
          isFalse);
      expect(FabricObject({'opacity': 0, 'fill': 'blue'}).isNotVisible(),
          isTrue);
      expect(FabricObject({'fill': 'blue', 'visible': false}).isNotVisible(),
          isTrue);
      expect(
          FabricObject(
                  {'fill': 'blue', 'width': 0, 'height': 0, 'strokeWidth': 0})
              .isNotVisible(),
          isTrue);
    });

    test('shouldCache', () {
      final object = FabricObject();
      object.objectCaching = false;
      expect(object.shouldCache(), isFalse);
      object.objectCaching = true;
      expect(object.shouldCache(), isTrue);
      final g = Group();
      g.ownCaching = true;
      object.parent = g;
      expect(object.shouldCache(), isFalse);
      g.ownCaching = false;
      expect(object.shouldCache(), isTrue);
    });

    test('hasStroke', () {
      final object = FabricObject({
        'fill': 'blue',
        'width': 100,
        'height': 100,
        'strokeWidth': 3,
        'stroke': 'black',
      });
      expect(object.hasStroke(), isTrue);
      object.stroke = '';
      expect(object.hasStroke(), isFalse);
      object.stroke = 'transparent';
      expect(object.hasStroke(), isFalse);
      object.stroke = 'black';
      object.strokeWidth = 0;
      expect(object.hasStroke(), isFalse);
    });

    test('hasFill', () {
      final object = FabricObject({'fill': 'blue', 'width': 100, 'height': 100});
      expect(object.hasFill(), isTrue);
      object.fill = '';
      expect(object.hasFill(), isFalse);
      object.fill = 'transparent';
      expect(object.hasFill(), isFalse);
    });

    test('toObject with clipPath', () {
      final object = FabricObject();
      object.clipPath = Rect({'width': 10, 'height': 10, 'inverted': true});
      final clipPath = object.toObject()['clipPath'] as Map<String, dynamic>;
      expect(clipPath['type'], 'Rect');
      expect(clipPath['inverted'], isTrue);
      expect(clipPath['absolutePositioned'], isFalse);
    });
  });

  group('StackedObject', () {
    test('isDescendantOf / getAncestors', () {
      final object = FabricObject();
      final parent = Group();
      final other = Group();
      expect(object.isDescendantOf(parent), isFalse);
      object.parent = parent;
      expect(object.isDescendantOf(parent), isTrue);
      expect(object.getAncestors(), [parent]);
      parent.parent = other;
      expect(object.isDescendantOf(other), isTrue);
      expect(object.getAncestors(), [parent, other]);
    });

    test('findCommonAncestors and isInFrontOf', () {
      final a = FabricObject();
      final b = FabricObject();
      final g = Group([a, b]);
      final AncestryComparison data = a.findCommonAncestors(b);
      expect(data.fork, [a]);
      expect(data.otherFork, [b]);
      expect(data.common, [g]);
      expect(a.isInFrontOf(b), isFalse);
      expect(b.isInFrontOf(a), isTrue);
      expect(a.isInFrontOf(a), isNull);
      expect(a.hasCommonAncestors(b), isTrue);
      expect(a.findCommonAncestors(g).common, [g]);
      expect(a.isInFrontOf(FabricObject()), isNull);
    });
  });
}
