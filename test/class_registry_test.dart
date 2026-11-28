// Port of fabric.js `src/ClassRegistry.spec.ts`.
//
// PORT NOTE: the Dart registry stores a [FabricClassEntry] (bundle of
// tear-offs) instead of a JS class; entries play the role of the classes and
// identity is checked with `same`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/class_registry.dart';
import 'package:fabric_dart/src/shapes/active_selection.dart';
import 'package:fabric_dart/src/shapes/i_text/i_text.dart';
import 'package:fabric_dart/src/shapes/rect.dart';
import 'package:test/test.dart';

const _set = FabricClassEntry(type: 'Set');

void main() {
  group('ClassRegistry', () {
    late ClassRegistry registry;
    setUp(() {
      registry = ClassRegistry();
    });

    test('will error if a class is request that is not registered', () {
      expect(
        () => registry.getClass('any'),
        throwsA(predicate((e) => '$e'.contains('No class registered for any'))),
      );
    });

    test('will return a class previously registered', () {
      registry.setClass(_set, 'any');
      expect(registry.getClass('any'), same(_set));
    });

    test('will check if a class was previously registered', () {
      expect(registry.has('any'), isFalse);
      registry.setClass(_set, 'any');
      expect(registry.has('any'), isTrue);
    });

    test('not specified will register the class using the type static prop',
        () {
      const set2 = FabricClassEntry(type: 'SetAbc');
      registry.setClass(set2);
      expect(registry.has('SetAbc'), isTrue);
      expect(registry.getClass('SetAbc'), same(set2), reason: 'exact match');
      expect(registry.getClass('setabc'), same(set2),
          reason: 'lowercase match');
      expect(() => registry.getClass('SETABC'), throwsA(anything),
          reason: 'is not a generic match');
    });

    test('has a method for SVG parsing classes', () {
      const set2 = FabricClassEntry(type: 'SETABC');
      registry.setSVGClass(set2);
      expect(registry.getSVGClass('SETABC'), isNull);
      expect(registry.getSVGClass('setabc'), same(set2));
    });

    test('can resolve different class for SVG and JSON', () {
      const testClass3 = FabricClassEntry(type: 'TestClass3');
      const testClass4 = FabricClassEntry(type: 'TestClass4');
      registry.setClass(testClass3, 'myCustomType');
      registry.setSVGClass(testClass4, 'myCustomType');
      final resolved = registry.getClass('myCustomType');
      final resolvedSvg = registry.getSVGClass('myCustomType');
      expect(resolved, isNot(same(resolvedSvg)),
          reason: 'resolved different classes');
    });

    test('legacy resolution preparation', () {
      // PORT NOTE: TS re-imports a fresh module; Dart has no module side
      // effects, so a fresh registry instance is empty until the defaults are
      // registered (which happens lazily for the global `classRegistry`).
      final freshRegistry = ClassRegistry();
      expect(freshRegistry.has('rect'), isFalse);
      expect(freshRegistry.has('i-text'), isFalse);
      expect(freshRegistry.has('activeSelection'), isFalse);
      expect(freshRegistry.has('object'), isFalse);
    });

    test('legacy resolution', () {
      expect(classRegistry.getClass('rect').fromObject, Rect.fromObject,
          reason: 'resolves Rect class correctly');
      expect(classRegistry.getClass('rect').type, Rect.classType);
      expect(classRegistry.getClass('i-text').fromObject, IText.fromObject,
          reason: 'resolves IText class correctly');
      expect(classRegistry.getClass('i-text').type, IText.classType);
      expect(classRegistry.getClass('activeSelection').fromObject,
          ActiveSelection.fromObject,
          reason: 'resolves ActiveSelection class correctly');
      expect(classRegistry.getClass('activeSelection').type,
          ActiveSelection.classType);
    });
  });
}
