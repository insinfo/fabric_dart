// Port of fabric.js `src/shapes/Object/StackedObject.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/canvas/canvas.dart';
import 'package:fabric_dart/src/shapes/active_selection.dart';
import 'package:fabric_dart/src/shapes/group.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:fabric_dart/src/shapes/object/object.dart';
import 'package:test/test.dart';

class TestObject extends FabricObject {
  TestObject({required String id}) : super() {
    this.id = id;
  }

  String get id => get('id') as String;
  set id(String value) => set('id', value);
}

class TestCollection extends Group {
  TestCollection({required String id}) : super() {
    this.id = id;
  }

  String get id => get('id') as String;
  set id(String value) => set('id', value);
}

class TestCanvas extends Canvas {
  TestCanvas({required String id}) : super() {
    this.id = id;
  }

  String get id => get('id') as String;
  set id(String value) => set('id', value);
}

typedef _Tree = ({
  TestObject object,
  TestObject other,
  TestCollection a,
  TestCollection b,
  TestCollection c,
  TestCanvas canvas,
});

_Tree prepareObjectsForTreeTesting() {
  return (
    object: TestObject(id: 'object'),
    other: TestObject(id: 'other'),
    a: TestCollection(id: 'a'),
    b: TestCollection(id: 'b'),
    c: TestCollection(id: 'c'),
    canvas: TestCanvas(id: 'canvas'),
  );
}

void main() {
  group('FabricObject stacking', () {
    test('isDescendantOf', () {
      final canvas = Canvas();
      final object = FabricObject();
      final parent = Group([]);
      parent.canvas = canvas;
      object.parent = parent;
      expect(object.isDescendantOf(parent), isTrue);
      object.parent = Group();
      object.parent!.parent = parent;
      expect(object.isDescendantOf(parent), isTrue);
      object.parent = null;
      expect(object.isDescendantOf(parent) == false, isTrue);
      object.canvas = canvas;
      expect(object.isDescendantOf(object) == false, isTrue);
      object.parent = parent;
      final activeSelection = ActiveSelection([object], {'canvas': canvas});
      expect(identical(object.group, activeSelection), isTrue);
      expect(identical(object.parent, parent), isTrue);
      expect(identical(object.canvas, canvas), isTrue);
      expect(object.isDescendantOf(parent), isTrue);
      expect(object.isDescendantOf(activeSelection), isTrue);
      // TS `delete object.parent`
      object.parent = null;
      expect(object.isDescendantOf(parent), isFalse);
      expect(object.isDescendantOf(activeSelection), isTrue);
    });

    test('getAncestors return type', () {
      final object = FabricObject();

      final parents = object.getAncestors();

      bool isGroup(Object? a) => a is Group;

      final ancestors = object.getAncestors();
      final parentAncestors = ancestors.where(isGroup).cast<Group>().toList();

      expect(parents, isNotNull);
      expect(parentAncestors, isNotNull);
    });

    test('getAncestors', () {
      final canvas = Canvas();
      final object = FabricObject();
      final parent = Group([]);
      final other = Group();

      expect(object.getAncestors(), isEmpty);
      object.parent = parent;
      expect(object.getAncestors(), [parent]);
      expect(object.getAncestors(), [parent]);
      parent.canvas = canvas;
      expect(object.getAncestors(), [parent]);
      parent.parent = other;
      expect(object.getAncestors(), [parent, other]);
      other.canvas = canvas;
      expect(object.getAncestors(), [parent, other]);
      // TS `delete object.parent`
      object.parent = null;
      expect(object.getAncestors(), isEmpty);
    });

    group('findCommonAncestors', () {
      String? getId(Object? obj) => (obj as dynamic).get('id') as String?;

      void findCommonAncestors(
        BaseFabricObject object,
        BaseFabricObject other,
        ({
          List<BaseFabricObject> fork,
          List<BaseFabricObject> otherFork,
          List<BaseFabricObject> common,
        }) expected,
      ) {
        final common = object.findCommonAncestors(other);
        expect(
            common.fork.map(getId).toList(), expected.fork.map(getId).toList());
        expect(common.otherFork.map(getId).toList(),
            expected.otherFork.map(getId).toList());
        expect(common.common.map(getId).toList(),
            expected.common.map(getId).toList());
        final oppositeCommon = other.findCommonAncestors(object);
        expect(oppositeCommon.fork.map(getId).toList(),
            expected.otherFork.map(getId).toList());
        expect(oppositeCommon.otherFork.map(getId).toList(),
            expected.fork.map(getId).toList());
        expect(oppositeCommon.common.map(getId).toList(),
            expected.common.map(getId).toList());
      }

      final tree = prepareObjectsForTreeTesting();
      final object = tree.object,
          other = tree.other,
          a = tree.a,
          b = tree.b,
          c = tree.c,
          canvas = tree.canvas;

      // PORT NOTE: in vitest the `findCommonAncestors(...)` assertions below
      // run while the `describe` body is collected; `package:test` does not
      // allow `expect` outside a test, so they run in `setUpAll` (before the
      // `it`s, as in vitest).
      setUpAll(() {
        // same object
        findCommonAncestors(
            object, object, (fork: [], otherFork: [], common: [object]));
        // foreign objects
        findCommonAncestors(
            object, other, (fork: [object], otherFork: [other], common: []));
        // same level
        a.add([object, other]);
        findCommonAncestors(
            object, other, (fork: [object], otherFork: [other], common: [a]));
        findCommonAncestors(
            object, a, (fork: [object], otherFork: [], common: [a]));
        findCommonAncestors(
            other, a, (fork: [other], otherFork: [], common: [a]));
        findCommonAncestors(
            a, object, (fork: [], otherFork: [object], common: [a]));
        findCommonAncestors(
            a, object, (fork: [], otherFork: [object], common: [a]));
        // different level
        a.remove([object]);
        b.add([object]);
        a.add([b]);
        findCommonAncestors(
            object, b, (fork: [object], otherFork: [], common: [b, a]));
        findCommonAncestors(b, a, (fork: [b], otherFork: [], common: [a]));
        findCommonAncestors(object, other,
            (fork: [object, b], otherFork: [other], common: [a]));
        // with common ancestor
        expect(c.size(), 0);
        c.add([a]);
        expect(c.size(), 1);
        findCommonAncestors(
            object, b, (fork: [object], otherFork: [], common: [b, a, c]));
        findCommonAncestors(b, a, (fork: [b], otherFork: [], common: [a, c]));
        findCommonAncestors(object, other,
            (fork: [object, b], otherFork: [other], common: [a, c]));
        findCommonAncestors(
            object, c, (fork: [object, b, a], otherFork: [], common: [c]));
        findCommonAncestors(
            other, c, (fork: [other, a], otherFork: [], common: [c]));
        findCommonAncestors(b, c, (fork: [b, a], otherFork: [], common: [c]));
        findCommonAncestors(a, c, (fork: [a], otherFork: [], common: [c]));
        //  deeper asymmetrical
        c.removeAll();
        expect(c.size(), 0);
        a.remove([other]);
        c.add([other, a]);
        findCommonAncestors(
            object, b, (fork: [object], otherFork: [], common: [b, a, c]));
        findCommonAncestors(b, a, (fork: [b], otherFork: [], common: [a, c]));
        findCommonAncestors(
            a, other, (fork: [a], otherFork: [other], common: [c]));
        findCommonAncestors(object, other,
            (fork: [object, b, a], otherFork: [other], common: [c]));
        findCommonAncestors(
            object, c, (fork: [object, b, a], otherFork: [], common: [c]));
        findCommonAncestors(
            other, c, (fork: [other], otherFork: [], common: [c]));
        findCommonAncestors(b, c, (fork: [b, a], otherFork: [], common: [c]));
        findCommonAncestors(a, c, (fork: [a], otherFork: [], common: [c]));
        //  with canvas
        a.removeAll();
        b.removeAll();
        c.removeAll();
        canvas.add([object, other]);
        findCommonAncestors(
            object, other, (fork: [object], otherFork: [other], common: []));
        findCommonAncestors(
            object, other, (fork: [object], otherFork: [other], common: []));
      });

      test('should be a function', () {
        // TS: `typeof object.findCommonAncestors === 'function'`
        expect(object.findCommonAncestors, isA<Function>());
      });
      test('_objects should be an array', () {
        expect(a.$objects, isA<List>());
      });
      test('_objects should be different', () {
        expect(identical(a.$objects, b.$objects), isFalse);
      });
    });

    test('isInFrontOf', () {
      void isInFrontOf(
        BaseFabricObject object,
        BaseFabricObject other,
        bool? expected,
      ) {
        final actual = object.isInFrontOf(other);
        expect(actual, expected);
        if (actual == expected && expected != null) {
          final actual2 = other.isInFrontOf(object);
          expect(!expected, actual2);
        }
      }

      final tree = prepareObjectsForTreeTesting();
      final object = tree.object,
          other = tree.other,
          a = tree.a,
          b = tree.b,
          c = tree.c,
          canvas = tree.canvas;
      expect(object.isInFrontOf, isA<Function>());
      expect(a.$objects, isA<List>());
      expect(!identical(a.$objects, b.$objects), isTrue);
      //  same object
      isInFrontOf(object, object, null);
      //  foreign objects
      isInFrontOf(object, other, null);
      //  same level
      a.add([object, other]);
      isInFrontOf(object, other, false);
      isInFrontOf(object, a, true);
      isInFrontOf(other, a, true);
      // different level
      a.remove([object]);
      b.add([object]);
      a.add([b]);
      isInFrontOf(object, b, true);
      isInFrontOf(b, a, true);
      isInFrontOf(object, other, true);
      //  with common ancestor
      expect(c.size(), 0); // 'c should be empty'
      c.add([a]);
      expect(c.size(), 1); // 'c should contain a'
      isInFrontOf(object, b, true);
      isInFrontOf(b, a, true);
      isInFrontOf(object, other, true);
      isInFrontOf(object, c, true);
      isInFrontOf(other, c, true);
      isInFrontOf(b, c, true);
      isInFrontOf(a, c, true);
      //  deeper asymmetrical
      c.removeAll();
      expect(c.size(), 0);
      a.remove([other]);
      c.add([other, a]);
      isInFrontOf(object, b, true);
      isInFrontOf(b, a, true);
      isInFrontOf(a, other, true);
      isInFrontOf(object, other, true);
      isInFrontOf(object, c, true);
      isInFrontOf(other, c, true);
      isInFrontOf(b, c, true);
      isInFrontOf(a, c, true);
      // with canvas
      a.removeAll();
      b.removeAll();
      c.removeAll();
      canvas.add([object, other]);
      isInFrontOf(object, other, false);
      // parent precedes canvas when checking ancestor
      a.add([object]);
      expect(identical(other.canvas, canvas), isTrue);
      expect(object.canvas, isNull); // because a is not on canvas
      isInFrontOf(object, other, null);
      canvas.insertAt(0, [a]);
      isInFrontOf(object, other, false);
      isInFrontOf(a, other, false);
      expect(identical(object.canvas, canvas),
          isTrue); // because a is now on a canvas
    });
  });
}
