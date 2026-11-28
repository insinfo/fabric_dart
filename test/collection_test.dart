// Port of fabric.js `src/Collection.spec.ts`.
//
// PORT NOTES:
// * `createCollectionMixin(FabricObject)` -> `FabricObject with Collection`.
// * TS rest parameters (`add(a, b)`, `insertAt(i, a, b)`, `remove(a, b)`) take
//   a `List` in Dart.
// * The TS spec uses plain object literals cast to `FabricObject`
//   (`{ prop: 4 }`); Dart needs real instances, so they are [_Plain] objects
//   carrying the same custom property.
@TestOn('browser')
library;

import 'package:fabric_dart/src/collection.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:fabric_dart/src/shapes/rect.dart';
import 'package:fabric_dart/src/typedefs.dart';
import 'package:test/test.dart';

late TestCollection collection;
late TestCollection collection2;
late List<FabricObject> added;
late List<FabricObject> removed;

class TestCollection extends FabricObject with Collection {
  @override
  void $onObjectAdded(FabricObject object) {
    added.add(object);
  }

  @override
  void $onObjectRemoved(FabricObject object) {
    removed.add(object);
  }
}

/// Stand-in for the TS object literals (`{ prop: 4 } as FabricObject`).
/// PORT NOTE: object literals have no `complexity` method, which the TS
/// Collection counts as 0; Dart objects always have one, so it returns 0 here.
class _Plain extends FabricObject {
  _Plain([Map<String, dynamic>? props]) {
    if (props != null) assign(props);
  }

  @override
  int complexity() => 0;
}

class _Complex extends _Plain {
  _Complex(this._complexity);
  final int _complexity;
  @override
  int complexity() => _complexity;
}

class A extends FabricObject {}

class B extends FabricObject {}

class C extends FabricObject {}

void main() {
  group('fabric.Collection', () {
    setUp(() {
      collection = TestCollection();
      collection2 = TestCollection();
      added = [];
      removed = [];
    });

    test('init', () {
      expect(collection.$objects, isA<List>(), reason: 'is array');
      expect(collection.$objects.length, 0, reason: 'is empty array');
      expect(collection2.$objects, isA<List>(), reason: 'is array');
      expect(collection2.$objects.length, 0, reason: 'is empty array');
      expect(collection.$objects, isNot(same(collection2.$objects)),
          reason: 'different array');
    });

    test('add', () {
      final obj = _Plain({'prop': 4});
      expect(collection.add, isA<Function>(), reason: 'has add method');
      expect(collection.$objects, isEmpty,
          reason: 'start with empty array of items');
      collection.add([obj]);
      expect(collection.$objects[0], same(obj),
          reason: 'add object in the array');
      expect(added.length, 1, reason: 'fired is 0');
      collection.add([obj]);
      expect(collection.$objects.length, 2,
          reason: 'we have 2 objects in collection');
      expect(collection.$objects, equals(added),
          reason: 'we have 2 objects in collection');
      collection.add([obj, obj, obj, obj]);
      expect(added.length, 6,
          reason: 'fired is incremented for every object added');
      expect(collection.$objects, equals(added),
          reason: 'we have 6 objects in collection');
      expect(collection.$objects.length, 6,
          reason: 'all objects have been added');
    });

    test('insertAt', () {
      final rect1 = Rect({'id': 1});
      final rect2 = Rect({'id': 2});
      final rect3 = Rect({'id': 3});
      final rect4 = Rect({'id': 4});
      final rect5 = Rect({'id': 5});
      final rect6 = Rect({'id': 6});
      final rect7 = Rect({'id': 7});
      final rect8 = Rect({'id': 8});
      final control = <Rect>[];
      final firingControl = <Rect>[];

      collection.add([rect1, rect2]);
      control.addAll([rect1, rect2]);
      added = [];

      expect(collection.insertAt, isA<Function>(),
          reason: 'should respond to `insertAt` method');

      void equalsControl() {
        expect(collection.getObjects().map((o) => o.get('id')).toList(),
            equals(control.map((o) => o.get('id')).toList()),
            reason: 'should equal control array');
        expect(collection.getObjects(), equals(control),
            reason: 'should equal control array');
        expect(added.map((o) => o.get('id')).toList(),
            equals(firingControl.map((o) => o.get('id')).toList()),
            reason: 'fired events should equal control array');
        expect(added, equals(firingControl),
            reason: 'fired events should equal control array');
      }

      collection.insertAt(1, [rect3]);
      control.insert(1, rect3);
      firingControl.add(rect3);
      equalsControl();
      collection.insertAt(0, [rect4]);
      control.insert(0, rect4);
      firingControl.add(rect4);
      equalsControl();
      collection.insertAt(2, [rect5]);
      control.insert(2, rect5);
      firingControl.add(rect5);
      equalsControl();
      collection.insertAt(2, [rect6]);
      control.insert(2, rect6);
      firingControl.add(rect6);
      equalsControl();
      collection.insertAt(3, [rect7, rect8]);
      control.insertAll(3, [rect7, rect8]);
      firingControl.addAll([rect7, rect8]);
      equalsControl();
      //  insert duplicates
      collection.insertAt(2, [rect1, rect2]);
      control.insertAll(2, [rect1, rect2]);
      firingControl.addAll([rect1, rect2]);
      equalsControl();
    });

    test('remove', () {
      final obj = _Plain({'prop': 4});
      final obj2 = _Plain({'prop': 2});
      final obj3 = _Plain({'prop': 3});
      collection.add([
        _Plain({'prop': 0}),
        _Plain({'prop': 1}),
        obj2,
        obj,
        obj3,
      ]);
      final previousLength = collection.$objects.length;
      expect(collection.remove, isA<Function>(), reason: 'has remove method');
      final returned = collection.remove([obj]);
      expect(returned, equals([obj]), reason: 'should return removed objects');
      expect(collection.remove([]), isA<List>(),
          reason: 'should return empty array');
      expect(
          collection.remove([
            _Plain({'prop': 'foo'})
          ]).length,
          0,
          reason: 'nothing removed');
      expect(collection.$objects.indexOf(obj), -1,
          reason: 'obj is no more in array');
      expect(collection.$objects.length, previousLength - 1,
          reason: 'length has changed');
      expect(removed, equals([obj]),
          reason: 'should have called _onObjectRemoved');
      final returned2 = collection.remove([obj2]);
      expect(removed, equals([obj, obj2]),
          reason: 'should have called _onObjectRemoved');
      expect(returned2, equals([obj2]),
          reason: 'should return removed objects');
      final returned3 = collection.remove([obj2]);
      expect(returned3, isEmpty, reason: 'should return removed objects');
      expect(removed, equals([obj, obj2]),
          reason: 'should not have called _onObjectRemoved');

      collection.add([obj2]);
      collection.add([obj]);
      collection.remove([obj2]);
      final previousLength2 = collection.$objects.length;
      removed = [];
      final returned4 = collection.remove([obj, obj3, obj2]);
      expect(returned4, equals([obj, obj3]),
          reason: 'should return removed objects');
      expect(collection.$objects.length, previousLength2 - 2,
          reason: 'we have 2 objects less');
      expect(removed, equals([obj, obj3]),
          reason: 'should have called _onObjectRemoved');
    });

    test('forEachObject', () {
      final obj = _Plain({'prop': false});
      final obj2 = _Plain({'prop': false});
      final obj3 = _Plain({'prop': false});
      var fired = 0;
      collection.add([obj2, obj, obj3]);
      expect(collection.forEachObject, isA<Function>(),
          reason: 'has forEachObject method');
      void callback(FabricObject o, int _, List<FabricObject> __) {
        o.set('prop', true);
        fired++;
      }

      collection.forEachObject(callback);
      expect(fired, collection.$objects.length,
          reason: 'fired once for every object');
      expect(obj.get('prop'), true, reason: 'fired for obj');
      expect(obj2.get('prop'), true, reason: 'fired for obj2');
      expect(obj3.get('prop'), true, reason: 'fired for obj3');
    });

    test('getObjects', () {
      final obj = A();
      final obj2 = B();
      final obj3 = C();
      collection.add([obj2, obj, obj3]);
      expect(collection.getObjects, isA<Function>(),
          reason: 'has getObjects method');
      final returned = collection.getObjects();
      expect(returned, isNot(same(collection.$objects)),
          reason: 'does not return a reference to _objects');
      expect(returned, equals([obj2, obj, obj3]), reason: 'returns objects');
    });

    test('item', () {
      final obj = _Plain({'type': 'a'});
      final obj2 = _Plain({'type': 'b'});
      const index = 1;
      collection.add([obj2, obj]);
      expect(collection.item, isA<Function>(), reason: 'has item method');
      final returned = collection.item(index);
      expect(returned, same(collection.$objects[index]),
          reason: 'return the object at index');
    });

    test('isEmpty', () {
      final obj = _Plain({'type': 'a'});
      final obj2 = _Plain({'type': 'b'});
      expect(collection.isEmpty, isA<Function>(), reason: 'has isEmpty method');
      final returned = collection.isEmpty();
      expect(returned, true, reason: 'collection is empty');
      collection.add([obj2, obj]);
      final returned2 = collection.isEmpty();
      expect(returned2, false, reason: 'collection is not empty');
    });

    test('size', () {
      final obj = _Plain({'type': 'a'});
      final obj2 = _Plain({'type': 'b'});
      expect(collection.size, isA<Function>(), reason: 'has size method');
      final returned = collection.size();
      expect(returned, isA<num>(), reason: 'returns a number');
      expect(returned, 0, reason: 'collection is empty');
      collection.add([obj2, obj]);
      final returned2 = collection.size();
      expect(returned2, 2, reason: 'collection has 2 objects');
    });

    test('contains', () {
      final obj = _Plain({'type': 'a'});
      expect(collection.contains, isA<Function>(),
          reason: 'has contains method');
      final returned = collection.contains(obj);
      expect(returned, isA<bool>(), reason: 'returns a boolean');
      expect(returned, false,
          reason: 'collection is empty so does not contains obj');
      collection.add([obj]);
      final returned2 = collection.contains(obj);
      expect(returned2, true, reason: 'collection contains obj');
      final obj2 = _Plain({'type': 'b'});
      collection2.add([obj2]);
      collection.add([collection2]);
      final returned3 = collection.contains(obj2);
      expect(returned3, false,
          reason: 'collection deeply contains obj, this check is shallow');
      final returned4 = collection.contains(obj2, false);
      expect(returned4, false,
          reason: 'collection deeply contains obj, this check is shallow');
      final returned5 = collection.contains(obj2, true);
      expect(returned5, true, reason: 'collection deeply contains obj');
    });

    test('complexity', () {
      final obj = _Plain({'type': 'a'});
      final obj2 = _Plain({'type': 'b'});
      expect(collection.complexity, isA<Function>(),
          reason: 'has complexity method');
      final returned = collection.complexity();
      expect(returned, isA<num>(), reason: 'returns a number');
      expect(returned, 0, reason: 'collection has complexity 0');
      collection.add([obj2, obj]);
      final returned2 = collection.complexity();
      expect(returned2, 0,
          reason:
              'collection has complexity 0 if objects have no complexity themselves');
      final complexObject = _Complex(9);
      final complexObject2 = _Complex(10);
      collection.add([complexObject, complexObject2]);
      final returned3 = collection.complexity();
      expect(returned3, 19, reason: 'collection has complexity 9 + 10');
    });

    group('collect objects', () {
      List<Rect> grid() => [
            Rect({'width': 10, 'height': 10, 'top': 0, 'left': 0}),
            Rect({'width': 10, 'height': 10, 'top': 0, 'left': 10}),
            Rect({'width': 10, 'height': 10, 'top': 10, 'left': 0}),
            Rect({'width': 10, 'height': 10, 'top': 10, 'left': 10}),
          ];

      test('method collects object contained in area', () {
        final [rect1, rect2, rect3, rect4] = grid();
        collection.add([rect1, rect2, rect3, rect4]);
        final collected = collection
            .collectObjects(TBBox(left: 1, top: 1, width: 15, height: 15));
        expect(collected.length, 4,
            reason: 'a rect that contains all objects collects them all');
        expect(collected[3], same(rect1),
            reason: 'contains rect1 as last object');
        expect(collected[2], same(rect2), reason: 'contains rect2');
        expect(collected[1], same(rect3), reason: 'contains rect3');
        expect(collected[0], same(rect4),
            reason: 'contains rect4 as first object');
      });

      test('method do not collects object if area is outside', () {
        final [rect1, rect2, rect3, rect4] = grid();
        collection.add([rect1, rect2, rect3, rect4]);
        final collected = collection
            .collectObjects(TBBox(left: 24, top: 24, width: 1, height: 1));
        expect(collected.length, 0,
            reason: 'a rect outside objects do not collect any of them');
      });

      test(
          'method collect included objects that are not touched by the selection sides',
          () {
        final rect1 = Rect({'width': 10, 'height': 10, 'top': 5, 'left': 5});
        collection.add([rect1]);
        final collected = collection
            .collectObjects(TBBox(left: 1, top: 1, width: 20, height: 20));
        expect(collected.length, 1,
            reason: 'a rect that contains all objects collects them all');
        expect(collected[0], same(rect1), reason: 'rect1 is collected');
      });

      test('method collect topmost object if no dragging occurs', () {
        final rect1 = Rect({'width': 10, 'height': 10, 'top': 0, 'left': 0});
        final rect2 = Rect({'width': 10, 'height': 10, 'top': 0, 'left': 0});
        final rect3 = Rect({'width': 10, 'height': 10, 'top': 0, 'left': 0});
        collection.add([rect1, rect2, rect3]);
        final collected = collection
            .collectObjects(TBBox(left: 1, top: 1, width: 0, height: 0));
        expect(collected.length, 3,
            reason: 'a rect that contains all objects collects them all');
      });

      test('method collect objects if the drag is inside the object', () {
        final rect1 = Rect({'width': 10, 'height': 10, 'top': 0, 'left': 0});
        final rect2 = Rect({'width': 10, 'height': 10, 'top': 0, 'left': 0});
        final rect3 = Rect({'width': 10, 'height': 10, 'top': 0, 'left': 0});
        collection.add([rect1, rect2, rect3]);
        final collected = collection
            .collectObjects(TBBox(left: 1, top: 1, width: 2, height: 2));
        expect(collected.length, 3,
            reason: 'a rect that contains all objects collects them all');
        expect(collected[0], same(rect3), reason: 'rect3 is collected');
        expect(collected[1], same(rect2), reason: 'rect2 is collected');
        expect(collected[2], same(rect1), reason: 'rect1 is collected');
      });

      test('method collects object fully contained in area', () {
        final [rect1, rect2, rect3, rect4] = grid();
        collection.add([rect1, rect2, rect3, rect4]);
        final collected = collection.collectObjects(
            TBBox(left: -6, top: -6, width: 30, height: 30),
            includeIntersecting: false);
        expect(collected.length, 4,
            reason: 'a rect that contains all objects collects them all');
        expect(collected[3], same(rect1),
            reason: 'contains rect1 as last object');
        expect(collected[2], same(rect2), reason: 'contains rect2');
        expect(collected[1], same(rect3), reason: 'contains rect3');
        expect(collected[0], same(rect4),
            reason: 'contains rect4 as first object');
      });

      test('method does not collect objects not fully contained', () {
        final [rect1, rect2, rect3, rect4] = grid();
        collection.add([rect1, rect2, rect3, rect4]);
        final collected = collection.collectObjects(
            TBBox(left: 0, top: 0, width: 20, height: 20),
            includeIntersecting: false);
        expect(collected.length, 1,
            reason: 'a rect intersecting objects does not collect those');
        expect(collected[0], same(rect4),
            reason: 'contains rect1 as only one fully contained');
      });
    });
  });
}
