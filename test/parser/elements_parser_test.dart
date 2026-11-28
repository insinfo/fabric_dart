// Port of fabric.js `src/parser/elements_parser.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/parser/load_svg_from_string.dart';
import 'package:fabric_dart/src/shapes/group.dart';
import 'package:test/test.dart';

String makeSVG(String defs, String body, [int size = 100]) =>
    '''<svg width="$size" height="$size" viewBox="0 0 $size $size" xmlns="http://www.w3.org/2000/svg">
  <defs>$defs</defs>
  $body
</svg>''';

const CIRCLE_CLIP =
    '<clipPath id="c"><circle cx="50" cy="50" r="40"/></clipPath>';

void main() {
  group('ElementsParser', () {
    group('clipPath handling', () {
      // Regression test for https://github.com/fabricjs/fabric.js/issues/10659
      test(
          'should not infinite-loop when the same clipPath is used at two nesting levels',
          () async {
        final svg = makeSVG(
          '<clipPath id="c"><circle cx="0" cy="0" r="50"/></clipPath>',
          '''<g clip-path="url(#c)">
          <g clip-path="url(#c)">
            <rect width="50" height="50" fill="red"/>
          </g>
        </g>''',
        );
        final objects = (await loadSVGFromString(svg)).objects;
        expect(objects, hasLength(1));
        expect(objects[0]!.getProperty('clipPath'), isNotNull);
        expect(objects[0]!.getProperty('clipPath'), isNot(isA<String>()));
      });

      test('should not infinite-loop with triple-nested same clipPath',
          () async {
        final svg = makeSVG(
          CIRCLE_CLIP,
          '''<g clip-path="url(#c)">
          <g clip-path="url(#c)">
            <g clip-path="url(#c)">
              <rect width="80" height="80" fill="blue"/>
            </g>
          </g>
        </g>''',
        );
        final objects = (await loadSVGFromString(svg)).objects;
        expect(objects, hasLength(1));
        expect(objects[0]!.getProperty('clipPath'), isNotNull);
        expect(objects[0]!.getProperty('clipPath'), isNot(isA<String>()));
      });

      test(
          'should resolve different clipPaths at different nesting levels independently',
          () async {
        final svg = makeSVG(
          '''<clipPath id="outer"><circle cx="50" cy="50" r="40"/></clipPath>
         <clipPath id="inner"><rect x="10" y="10" width="80" height="80"/></clipPath>''',
          '''<g clip-path="url(#outer)">
          <g clip-path="url(#inner)">
            <rect width="60" height="60" fill="green"/>
          </g>
        </g>''',
        );
        final objects = (await loadSVGFromString(svg)).objects;
        expect(objects, hasLength(1));
        expect(objects[0]!.getProperty('clipPath'), isNotNull);
        expect(objects[0]!.getProperty('clipPath'), isNot(isA<String>()));
      });

      test('should resolve a multi-shape clipPath as a Group', () async {
        final svg = makeSVG(
          '''<clipPath id="multi">
          <circle cx="50" cy="50" r="40"/>
          <rect x="100" y="0" width="50" height="50"/>
        </clipPath>''',
          '''<g clip-path="url(#multi)">
          <g clip-path="url(#multi)">
            <rect width="200" height="200" fill="purple"/>
          </g>
        </g>''',
          200,
        );
        final objects = (await loadSVGFromString(svg)).objects;
        expect(objects, hasLength(1));
        expect(objects[0]!.getProperty('clipPath'), isNotNull);
        expect(objects[0]!.getProperty('clipPath'), isA<Group>());
      });

      test(
          'should delete clipPath property when it references a non-existent id',
          () async {
        final svg = makeSVG(
          '',
          '''<g clip-path="url(#nonExistent)">
          <rect width="50" height="50" fill="orange"/>
        </g>''',
        );
        final objects = (await loadSVGFromString(svg)).objects;
        expect(objects, hasLength(1));
        expect(objects[0]!.getProperty('clipPath'), isNull);
      });

      test(
          'should resolve clipPath applied directly on an element (not a group)',
          () async {
        final svg = makeSVG(
          CIRCLE_CLIP,
          '<rect clip-path="url(#c)" width="100" height="100" fill="yellow"/>',
        );
        final objects = (await loadSVGFromString(svg)).objects;
        expect(objects, hasLength(1));
        expect(objects[0]!.getProperty('clipPath'), isNotNull);
        expect(objects[0]!.getProperty('clipPath'), isNot(isA<String>()));
      });

      test(
          'should handle same clipPath on a group and on direct child elements',
          () async {
        final svg = makeSVG(
          CIRCLE_CLIP,
          '''<g clip-path="url(#c)">
          <rect clip-path="url(#c)" width="100" height="100" fill="red"/>
          <circle clip-path="url(#c)" cx="50" cy="50" r="30" fill="blue"/>
        </g>''',
        );
        final objects = (await loadSVGFromString(svg)).objects;
        for (final obj in objects) {
          expect(obj!.getProperty('clipPath'), isNotNull);
          expect(obj.getProperty('clipPath'), isNot(isA<String>()));
        }
      });

      test('should resolve clipPath when transforms are present on groups',
          () async {
        final svg = makeSVG(
          CIRCLE_CLIP,
          '''<g clip-path="url(#c)" transform="scale(0.8)">
          <g clip-path="url(#c)" transform="translate(10,10)">
            <rect width="100" height="100" fill="red"/>
          </g>
        </g>''',
        );
        final objects = (await loadSVGFromString(svg)).objects;
        expect(objects, hasLength(1));
        expect(objects[0]!.getProperty('clipPath'), isNotNull);
        expect(objects[0]!.getProperty('clipPath'), isNot(isA<String>()));
      });
    });
  });
}
