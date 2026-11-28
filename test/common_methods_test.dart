// Port of fabric.js `src/CommonMethods.spec.ts`.
//
// PORT NOTE: the `expectTypeOf` assertions are compile-time checks of the TS
// typings; Dart's `get` returns `dynamic`, so they become runtime `isA` checks.
@TestOn('browser')
library;

import 'package:fabric_dart/src/shapes/rect.dart';
import 'package:test/test.dart';

class NamedRect extends Rect {
  NamedRect([super.options]);

  String label = 'example';

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'label':
        return label;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'label':
        label = value as String;
        break;
      default:
        super.setProperty(key, value);
    }
  }
}

void main() {
  group('CommonMethods', () {
    test('infers the type of known properties', () {
      final rect = Rect({'width': 10, 'visible': false, 'fill': null});
      expect(rect.get('width'), isA<num>());
      expect(rect.get('visible'), isA<bool>());
      expect(rect.get('width'), 10);
      expect(rect.get('visible'), false);
      expect(rect.get('fill'), isNull);
    });

    test('infers the type of properties declared by subclasses', () {
      final rect = NamedRect();
      expect(rect.get('label'), isA<String>());
      expect(rect.get('label'), 'example');
    });

    test('preserves access to dynamic properties', () {
      final rect = Rect();
      const String property = 'customProperty';
      rect.set(property, 'custom value');
      expect(rect.get(property), 'custom value');
      expect(rect.get('missingProperty'), isNull);
    });
  });
}
