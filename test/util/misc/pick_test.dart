// Port of fabric.js `src/util/misc/pick.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/util/misc/pick.dart';
import 'package:test/test.dart';

void main() {
  group('pick', () {
    group('pick', () {
      test('infers selected readonly keys and skips missing properties', () {
        final source = <String, dynamic>{'foo': 'bar', 'baz': true};
        final destination = pick(source, const ['foo', 'bar']);

        // PORT NOTE: `expectTypeOf` is a compile-time TS check; the Dart
        // result is always `Map<String, dynamic>`.
        expect(destination, isA<Map<String, dynamic>>());
        expect(destination, {'foo': 'bar'});
      });

      test('correctly picks properties from objects', () {
        final source = <String, dynamic>{
          'foo': 'bar',
          'baz': 123,
          'qux': () {},
        };

        var destination = pick(source);
        expect(destination['foo'], isNull);
        expect(destination['baz'], isNull);
        expect(destination['qux'], isNull);

        destination = pick(source, ['foo']);
        expect(destination['foo'], 'bar');
        expect(destination['baz'], isNull);
        expect(destination['qux'], isNull);

        destination = pick(source, ['foo', 'baz', 'ffffffffff']);
        expect(destination['foo'], 'bar');
        expect(destination['baz'], 123);
        expect(destination['qux'], isNull);
        expect(destination['ffffffffff'], isNull);
        expect(destination.containsKey('ffffffffff'), isFalse);
      });
    });
  });
}
