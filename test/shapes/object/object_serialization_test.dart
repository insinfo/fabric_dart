// Port of fabric.js `src/shapes/Object/ObjectSerialization.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:fabric_dart/src/shapes/object/object.dart';
import 'package:fabric_dart/src/shapes/rect.dart';
import 'package:test/test.dart';

/// TS `expect(obj).toMatchObject(props)` on an instance.
void _expectMatchObject(BaseFabricObject obj, Map<String, dynamic> props) {
  props.forEach((key, value) => expect(obj.get(key), value, reason: key));
}

void main() {
  group('FabricObject toObject', () {
    test('without custom properties', () {
      final obj = FabricObject({'name': 'test1', 'key2': 'value2'});
      _expectMatchObject(obj, {'name': 'test1', 'key2': 'value2'});
      final serialized = obj.toObject();
      expect(serialized.containsKey('name'), isFalse);
      expect(serialized.containsKey('key2'), isFalse);
    });
    test('with custom properties', () {
      final obj = FabricObject({'name': 'test1', 'key2': 'value2'});
      _expectMatchObject(obj, {'name': 'test1', 'key2': 'value2'});
      final serialized = obj.toObject(['name']);
      expect(serialized['name'], 'test1');
      expect(serialized.containsKey('key2'), isFalse);
    });
    test('with default custom properties', () {
      FabricObject.customProperties = ['key2'];
      final obj = FabricObject({'name': 'test1', 'key2': 'value2'});
      _expectMatchObject(obj, {'name': 'test1', 'key2': 'value2'});
      final serialized = obj.toObject();
      expect(serialized.containsKey('name'), isFalse);
      expect(serialized['key2'], 'value2');
    });
    test('with both custom properties', () {
      FabricObject.customProperties = ['key2'];
      final obj = FabricObject({'name': 'test1', 'key2': 'value2'});
      _expectMatchObject(obj, {'name': 'test1', 'key2': 'value2'});
      final serialized = obj.toObject(['name']);
      expect(serialized['name'], 'test1');
      expect(serialized['key2'], 'value2');
    });
    test('customProperties gets cloned', () async {
      FabricObject.customProperties = ['key2', 'name'];
      final obj = FabricObject({'name': 'test1', 'key2': 'value2'});
      _expectMatchObject(obj, {'name': 'test1', 'key2': 'value2'});
      final clone = await obj.clone();
      _expectMatchObject(clone, {'name': 'test1', 'key2': 'value2'});
    });
    test('with both custom properties', () {
      BaseFabricObject.customProperties = ['key2', 'name'];
      Rect.customProperties = ['key1'];
      final obj = Rect({'name': 'test1', 'key2': 'value2', 'key1': 'value1'});
      _expectMatchObject(obj, {
        'name': 'test1',
        'key2': 'value2',
        'key1': 'value1',
      });
      final serialized = obj.toObject();
      expect(serialized['name'], 'test1');
      expect(serialized['key2'], 'value2');
      expect(serialized['key1'], 'value1');
    });
  });
}
