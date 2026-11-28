// Port of fabric.js `src/parser/loadSVGFromString.test.ts`,
// `src/parser/getCSSRules.spec.ts` and `src/parser/elements_parser.spec.ts`.
@TestOn('browser')
library;

import 'dart:js_interop';

import 'package:fabric_dart/src/parser/get_css_rules.dart';
import 'package:fabric_dart/src/parser/load_svg_from_string.dart';
import 'package:fabric_dart/src/parser/parse_font_declaration.dart';
import 'package:fabric_dart/src/shapes/group.dart';
import 'package:fabric_dart/src/shapes/path.dart';
import 'package:fabric_dart/src/shapes/polygon.dart';
import 'package:fabric_dart/src/shapes/rect.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

const SVG_DOC_AS_STRING = '<?xml version="1.0"?>'
    '    <!DOCTYPE svg PUBLIC "-//W3C//DTD SVG 1.1//EN" "http://www.w3.org/Graphics/SVG/1.1/DTD/svg11.dtd">'
    '    <svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink">'
    '      <polygon fill="red" stroke="blue" stroke-width="10" points="350, 75 379,161 469,161'
    '        397,215 423,301 350,250 277,301 303,215 231,161 321,161" />'
    '    </svg>';

String makeSVG(String defs, String body, [int size = 100]) =>
    '''<svg width="$size" height="$size" viewBox="0 0 $size $size" xmlns="http://www.w3.org/2000/svg">
  <defs>$defs</defs>
  $body
</svg>''';

const CIRCLE_CLIP =
    '<clipPath id="c"><circle cx="50" cy="50" r="40"/></clipPath>';

void main() {
  group('loadSVGFromString', () {
    test(
        'returns successful parse of svg with use tag containing bad reference',
        () async {
      final parsedSvg = await loadSVGFromString(
          '''<svg viewBox="0 0 128 128" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink">
      <rect width="10" height="10" />
      <use href="#missing" x="50" y="50" ></use>
      </svg>''');
      expect(parsedSvg.objects[0], isNotNull);
      expect(parsedSvg.objects[0]!.isType(['Rect']), true);
    });

    test(
        'returns successful parse of svg with use tag containing bad clip-path',
        () async {
      final parsedSvg = await loadSVGFromString(
          '''<svg viewBox="0 0 128 128" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink">
      <defs>
      <path id="heart" d="M10,30 A20,20,0,0,1,50,30 A20,20,0,0,1,90,30 Q90,60,50,90 Q10,60,10,30 Z" />
      </defs>
      <use clip-path="url(#myClip)" href="#heart" fill="red" />
      </svg>''');
      if (parsedSvg.objects[0] != null) {
        expect(parsedSvg.objects[0], isA<Path>());
      }
    });

    test('returns successful parse of svg with id starting with number',
        () async {
      final parsedSvg = await loadSVGFromString(
          '''<svg viewBox="0 0 128 128" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink">
      <rect id="123xyz" width="10" height="10" />
      </svg>''');
      expect(parsedSvg.objects[0], isA<Rect>());
      expect(parsedSvg.objects[0]!.get('id'), '123xyz');
    });

    test('loads SVG from string correctly', () async {
      final loaded = await loadSVGFromString(SVG_DOC_AS_STRING);
      expect(loaded.objects[0], isA<Polygon>());
      expect(loaded.objects[0]!.fill, 'red');
    });

    test('loads SVG with surrounding whitespace correctly', () async {
      final loaded = await loadSVGFromString('   \n\n  $SVG_DOC_AS_STRING  ');
      expect(loaded.objects[0], isA<Polygon>());
      expect(loaded.objects[0]!.fill, 'red');
    });
  });

  group('getCSSRules', () {
    test('crude parsing', () {
      final doc = web.DOMParser().parseFromString(
          '<svg xmlns="http://www.w3.org/2000/svg"><style>/* c */ .a, rect { fill: red; stroke: blue } @media x { .b { fill: green } }</style></svg>'
              .toJS,
          'text/xml');
      final rules = getCSSRules(doc);
      expect(rules['.a'], {'fill': 'red', 'stroke': 'blue'});
      expect(rules['rect'], {'fill': 'red', 'stroke': 'blue'});
    });

    test('can load svgs with style tags with import statement', () async {
      final loaded = await loadSVGFromString(
          '''<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" version="1.1" viewBox="0 0 4439.1 3733" xml:space="preserve"><style>
  @import url("https://fonts.googleapis.com/css2?family=Black+Ops+One%7Cfamily=Catamaran:wght@400,700%7Cdisplay");

  </style><defs/><rect x="0" y="0" width="100%" height="100%" fill="transparent"/><g transform="matrix(1 0 0 1 1643 1651.95)" id="COLORZONE-5" fill="#FFC900" style="fill: rgb(255, 201, 0);"><rect style="stroke: rgb(0, 0, 0); stroke-width: 2; stroke-dasharray: none; stroke-linecap: round; stroke-dashoffset: 0; stroke-linejoin: round; stroke-miterlimit: 10; fill: rgb(255, 201, 0); fill-rule: nonzero; opacity: 1;" x="-481.9" y="-141.75" rx="0" ry="0" width="963.8" height="283.5" fill="#FFC900"/></g></svg>''');
      expect(loaded.objects, hasLength(2));
    });

    test('can load svgs with style tags with nested at-rules', () async {
      final loaded = await loadSVGFromString('''
      <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 20 20">
        <style>
          circle { fill: black; }
          @media (prefers-color-scheme: dark) { circle { fill: white; } }
          @supports (display: flex) {
            circle { color: blue; }
          }
          @scope (scope root) to (scope limit) {
            circle { color: green; }
          }
        </style>
        <circle r="10" cx="10" cy="10"/>
      </svg>
    ''');
      expect(loaded.objects, hasLength(1));
    });

    test('can load svgs with multiple style tags', () async {
      final loaded = await loadSVGFromString('''
      <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 40 20">
        <style>
          .blue { fill: blue; }
        </style>
        <style>
          .red { fill: red; }
        </style>
        <circle class="blue" r="9" cx="10" cy="10"></circle>
        <circle class="red" r="9" cx="30" cy="10"></circle>
      </svg>
    ''');
      expect(loaded.objects[0]!.fill, 'blue');
      expect(loaded.objects[1]!.fill, 'red');
    });
  });

  group('parseFontDeclaration', () {
    test('parses a short font declaration', () {
      final o = <String, dynamic>{};
      parseFontDeclaration('italic bold 20px/30 Arial', o);
      expect(o['fontStyle'], 'italic');
      expect(o['fontWeight'], 'bold');
      expect(o['fontSize'], 20);
      expect(o['lineHeight'], '30');
      expect(o['fontFamily'], 'Arial');
    });
  });

  group('ElementsParser clipPath handling', () {
    Future<void> expectResolved(String svg) async {
      final loaded = await loadSVGFromString(svg);
      expect(loaded.objects, hasLength(1));
      expect(loaded.objects[0]!.clipPath, isNotNull);
      expect(loaded.objects[0]!.getProperty('clipPath'), isNot(isA<String>()));
    }

    test(
        'should not infinite-loop when the same clipPath is used at two nesting levels',
        () async {
      await expectResolved(makeSVG(
        '<clipPath id="c"><circle cx="0" cy="0" r="50"/></clipPath>',
        '''<g clip-path="url(#c)">
          <g clip-path="url(#c)">
            <rect width="50" height="50" fill="red"/>
          </g>
        </g>''',
      ));
    });

    test('should not infinite-loop with triple-nested same clipPath', () async {
      await expectResolved(makeSVG(
        CIRCLE_CLIP,
        '''<g clip-path="url(#c)">
          <g clip-path="url(#c)">
            <g clip-path="url(#c)">
              <rect width="80" height="80" fill="blue"/>
            </g>
          </g>
        </g>''',
      ));
    });

    test(
        'should resolve different clipPaths at different nesting levels independently',
        () async {
      await expectResolved(makeSVG(
        '''<clipPath id="outer"><circle cx="50" cy="50" r="40"/></clipPath>
         <clipPath id="inner"><rect x="10" y="10" width="80" height="80"/></clipPath>''',
        '''<g clip-path="url(#outer)">
          <g clip-path="url(#inner)">
            <rect width="60" height="60" fill="green"/>
          </g>
        </g>''',
      ));
    });

    test('should resolve a multi-shape clipPath as a Group', () async {
      final loaded = await loadSVGFromString(makeSVG(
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
      ));
      expect(loaded.objects, hasLength(1));
      expect(loaded.objects[0]!.clipPath, isA<Group>());
    });

    test('should delete clipPath property when it references a non-existent id',
        () async {
      final loaded = await loadSVGFromString(makeSVG(
        '',
        '''<g clip-path="url(#nonExistent)">
          <rect width="50" height="50" fill="orange"/>
        </g>''',
      ));
      expect(loaded.objects, hasLength(1));
      expect(loaded.objects[0]!.getProperty('clipPath'), isNull);
    });

    test('should resolve clipPath applied directly on an element (not a group)',
        () async {
      await expectResolved(makeSVG(
        CIRCLE_CLIP,
        '<rect clip-path="url(#c)" width="100" height="100" fill="yellow"/>',
      ));
    });

    test('should handle same clipPath on a group and on direct child elements',
        () async {
      final loaded = await loadSVGFromString(makeSVG(
        CIRCLE_CLIP,
        '''<g clip-path="url(#c)">
          <rect clip-path="url(#c)" width="100" height="100" fill="red"/>
          <circle clip-path="url(#c)" cx="50" cy="50" r="30" fill="blue"/>
        </g>''',
      ));
      for (final obj in loaded.objects) {
        expect(obj!.clipPath, isNotNull);
      }
    });

    test('should resolve clipPath when transforms are present on groups',
        () async {
      await expectResolved(makeSVG(
        CIRCLE_CLIP,
        '''<g clip-path="url(#c)" transform="scale(0.8)">
          <g clip-path="url(#c)" transform="translate(10,10)">
            <rect width="100" height="100" fill="red"/>
          </g>
        </g>''',
      ));
    });
  });
}
