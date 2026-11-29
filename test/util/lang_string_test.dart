// Port of fabric.js `src/util/lang_string.spec.ts`.
@TestOn('browser')
library;

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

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

      // Dart-only: the Latin-1 fast path must match Intl.Segmenter.
      test('Latin-1 strings split like Intl.Segmenter (port extra)', () {
        final ctor =
            (globalContext['Intl'] as JSObject)['Segmenter'] as JSFunction;
        final segmenter = ctor.callAsConstructor<JSObject>(
            null, JSObject()..['granularity'] = 'grapheme'.toJS);
        List<String> segment(String s) => (globalContext['Array'] as JSObject)
            .callMethod<JSArray<JSObject>>('from'.toJS,
                segmenter.callMethod<JSObject>('segment'.toJS, s.toJS))
            .toDart
            .map((e) => (e['segment'] as JSString).toDart)
            .toList();
        final all = String.fromCharCodes(List.generate(256, (i) => i));
        final samples = <String>[
          '',
          all,
          '\r\n',
          'a\r\nb\n\rc\r\r\n\n',
          'Ação é útil, não? ¿Señor Müller\u00ad!',
          'tab\there\u0085next\u00a0nbsp',
        ];
        for (var i = 0; i < 256; i++) {
          for (var j = 0; j < 256; j += 7) {
            samples.add(String.fromCharCodes([i, j, i]));
          }
        }
        for (final s in samples) {
          expect(graphemeSplit(s), segment(s), reason: s.codeUnits.join(','));
        }
        // non Latin-1 strings still go through the segmenter
        expect(graphemeSplit('e\u0301x'), ['e\u0301', 'x']);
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
