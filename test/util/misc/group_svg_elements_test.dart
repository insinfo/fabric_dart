// Port of fabric.js `src/util/misc/groupSVGElements.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/parser/load_svg_from_string.dart';
import 'package:fabric_dart/src/shapes/group.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:fabric_dart/src/shapes/polygon.dart';
import 'package:fabric_dart/src/util/misc/group_svg_elements.dart';
import 'package:test/test.dart';

// JS strings use `\` line continuations: the following line's indentation is
// part of the string.
const SVG_WITH_1_ELEMENT = '<?xml version="1.0"?>'
    '    <!DOCTYPE svg PUBLIC "-//W3C//DTD SVG 1.1//EN" "http://www.w3.org/Graphics/SVG/1.1/DTD/svg11.dtd">'
    '    <svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink">'
    '      <polygon fill="red" stroke="blue" stroke-width="10" points="350, 75 379,161 469,161'
    '        397,215 423,301 350,250 277,301 303,215 231,161 321,161" />'
    '    </svg>';

const SVG_WITH_2_ELEMENTS = '<?xml version="1.0"?>'
    '    <!DOCTYPE svg PUBLIC "-//W3C//DTD SVG 1.1//EN" "http://www.w3.org/Graphics/SVG/1.1/DTD/svg11.dtd">'
    '    <svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink">'
    '      <polygon fill="red" stroke="blue" stroke-width="10" points="350, 75 379,161 469,161'
    '        397,215 423,301 350,250 277,301 303,215 231,161 321,161" />'
    '      <polygon fill="red" stroke="blue" stroke-width="10" points="350, 75 379,161 469,161'
    '        397,215 423,301 350,250 277,301 303,215 231,161 321,161" />'
    '    </svg>';

void main() {
  group('groupSVGElements', () {
    group('groupSVGElements', () {
      test('returns the element when only one SVG element is provided',
          () async {
        final out = await loadSVGFromString(SVG_WITH_1_ELEMENT);
        final group1 = groupSVGElements(
            out.objects.whereType<FabricObject>().toList(), out.options);

        expect(group1 is Polygon, isTrue);
      });

      test('returns a Group when multiple SVG elements are provided', () async {
        final out = await loadSVGFromString(SVG_WITH_2_ELEMENTS);
        final group2 = groupSVGElements(
            out.objects.whereType<FabricObject>().toList(), out.options);

        expect(group2, isA<Group>());
      });
    });
  });
}
