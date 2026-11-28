// Port of fabric.js `src/parser/loadSVGFromString.test.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/parser/load_svg_from_string.dart';
import 'package:fabric_dart/src/shapes/path.dart';
import 'package:fabric_dart/src/shapes/polygon.dart';
import 'package:fabric_dart/src/shapes/rect.dart';
import 'package:test/test.dart';

// The TS string uses `\` line continuations: lines are joined without the
// newline but keep their leading spaces.
const SVG_DOC_AS_STRING = '<?xml version="1.0"?>'
    '    <!DOCTYPE svg PUBLIC "-//W3C//DTD SVG 1.1//EN" "http://www.w3.org/Graphics/SVG/1.1/DTD/svg11.dtd">'
    '    <svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink">'
    '      <polygon fill="red" stroke="blue" stroke-width="10" points="350, 75 379,161 469,161'
    '        397,215 423,301 350,250 277,301 303,215 231,161 321,161" />'
    '    </svg>';

void main() {
  group('loadSVGFromString', () {
    test(
        'returns successful parse of svg with use tag containing bad reference',
        () async {
      // in this case, ignore bad use but still load rest of svg
      const str =
          '''<svg viewBox="0 0 128 128" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink">
      <rect width="10" height="10" />
      <use href="#missing" x="50" y="50" ></use>
      </svg>''';

      final parsedSvg = await loadSVGFromString(str);
      expect(parsedSvg.objects[0], isNotNull);
      if (parsedSvg.objects[0] != null) {
        expect(parsedSvg.objects[0]!.isType(['Rect']), true);
      }
    });

    test(
        'returns successful parse of svg with use tag containing bad clip-path',
        () async {
      // in this case, load svg but ignore clip-path attribute in <use>
      const str =
          '''<svg viewBox="0 0 128 128" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink">
      <defs>
      <path id="heart" d="M10,30 A20,20,0,0,1,50,30 A20,20,0,0,1,90,30 Q90,60,50,90 Q10,60,10,30 Z" />
      </defs>
      <use clip-path="url(#myClip)" href="#heart" fill="red" />
      </svg>''';

      final parsedSvg = await loadSVGFromString(str);
      if (parsedSvg.objects[0] != null) {
        expect(parsedSvg.objects[0] is Path, true);
      }
    });

    test('returns successful parse of svg with id starting with number',
        () async {
      const str =
          '''<svg viewBox="0 0 128 128" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink">
      <rect id="123xyz" width="10" height="10" />
      </svg>''';

      final parsedSvg = await loadSVGFromString(str);

      final first = parsedSvg.objects[0];
      expect(first is Rect ? first.get('id') : false, '123xyz');
    });

    test('loads SVG from string correctly', () async {
      expect(loadSVGFromString, isA<Function>());

      final loaded = await loadSVGFromString(SVG_DOC_AS_STRING);
      final loadedObjects = loaded.objects;
      expect(loadedObjects[0], isA<Polygon>());
      expect(loadedObjects[0]!.fill, 'red');
    });

    test('loads SVG with surrounding whitespace correctly', () async {
      final loaded = await loadSVGFromString('   \n\n  $SVG_DOC_AS_STRING  ');
      final objects = loaded.objects;
      expect(objects[0], isA<Polygon>());
      expect(objects[0]!.fill, 'red');
    });
  });
}
