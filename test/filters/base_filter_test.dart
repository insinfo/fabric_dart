// Port of fabric.js `src/filters/BaseFilter.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/filters/base_filter.dart';
import 'package:test/test.dart';

class SimpleFilter extends BaseFilter {
  SimpleFilter([super.options]);

  static const String classType = '?';
  @override
  String get constructorType => classType;
}

void main() {
  group('Extended filters', () {
    test('can export', () {
      final f = SimpleFilter();
      final serialized = f.toObject();
      expect(serialized, {'type': '?'});
    });

    test('keeps unknown options as extra properties', () {
      final f = SimpleFilter({'type': 'ignored', 'property': 'x'});
      expect(f.type, '?');
      expect(f.getProperty('property'), 'x');
      expect(f.getProperty('type'), isNull);
    });
  });
}
