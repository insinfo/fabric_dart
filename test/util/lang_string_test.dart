// Port of fabric.js `src/util/lang_string.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/util/lang_string.dart';
import 'package:test/test.dart';

void main() {
  group('lang_string', () {
    group('string.graphemeSplit', () {
      test('correctly splits strings including emojis into graphemes', () {
        expect(graphemeSplit('foo'), ['f', 'o', 'o']);
        expect(graphemeSplit('f🙂o'), ['f', '🙂', 'o']);
      });

      test('correctly splits strings including flag emojis into graphmes', () {
        expect(graphemeSplit('f🇱🇹🇱🇹o'), ['f', '🇱🇹', '🇱🇹', 'o']);
      });

      test('correctly splits strings including new emojis into graphmes', () {
        expect(graphemeSplit('f🧚🏿‍♂️o'), ['f', '🧚🏿‍♂️', 'o']);
      });
    });

    group('string.escapeXml', () {
      test('properly escapes XML special characters in strings', () {
        // borrowed from Prototype.js
        expect(escapeXml('foo bar'), 'foo bar');
        expect(escapeXml('foo <span>bar</span>'),
            'foo &lt;span&gt;bar&lt;/span&gt;');

        expect(
          escapeXml(
              'a<a href="blah">blub</a>b<span><div></div></span>cdef<strong>!!!!</strong>g'),
          'a&lt;a href=&quot;blah&quot;&gt;blub&lt;/a&gt;b&lt;span&gt;&lt;div&gt;&lt;/div&gt;&lt;/span&gt;cdef&lt;strong&gt;!!!!&lt;/strong&gt;g',
        );

        expect(escapeXml('1\n2'), '1\n2');
      });
    });

    group('string.capitalize', () {
      test('correctly capitalizes strings', () {
        expect(capitalize('foo'), 'Foo');
        expect(capitalize(''), '');
        expect(capitalize('Foo'), 'Foo');
        expect(capitalize('foo-bar-baz'), 'Foo-bar-baz');
        expect(capitalize('FOO'), 'Foo');
        expect(capitalize('FoobaR'), 'Foobar');
        expect(capitalize('2foo'), '2foo');
      });
    });

    // Extra (port phase) cases kept from the former aggregated
    // `test/util/misc/misc_test.dart`.
    test(
        'escapeXml quotes / numbers and capitalize firstLetterOnly (port extra)',
        () {
      expect(escapeXml('<"\'&>'), '&lt;&quot;&apos;&amp;&gt;');
      expect(escapeXml(10.0), '10');
      expect(capitalize('FoobaR', true), 'FoobaR');
    });
  });
}
