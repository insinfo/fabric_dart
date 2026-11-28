// Port of fabric.js `src/util/misc/svgParsing.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/typedefs.dart';
import 'package:fabric_dart/src/util/internals/js_compat.dart';
import 'package:fabric_dart/src/util/misc/svg_parsing.dart';
import 'package:test/test.dart';

void main() {
  group('svgParsing', () {
    group('getSvgAttributes', () {
      test('returns the correct attributes for SVG elements', () {
        expect(getSvgAttributes(''),
            ['instantiated_by_use', 'style', 'id', 'class'],
            reason: 'common attribs');

        expect(
            getSvgAttributes('linearGradient'),
            [
              'instantiated_by_use',
              'style',
              'id',
              'class',
              'x1',
              'y1',
              'x2',
              'y2',
              'gradientUnits',
              'gradientTransform',
            ],
            reason: 'linearGradient attribs');

        expect(
            getSvgAttributes('radialGradient'),
            [
              'instantiated_by_use',
              'style',
              'id',
              'class',
              'gradientUnits',
              'gradientTransform',
              'cx',
              'cy',
              'r',
              'fx',
              'fy',
              'fr',
            ],
            reason: 'radialGradient attribs');

        expect(
            getSvgAttributes('stop'),
            [
              'instantiated_by_use',
              'style',
              'id',
              'class',
              'offset',
              'stop-color',
              'stop-opacity',
            ],
            reason: 'stop attribs');
      });
    });

    group('parseUnit', () {
      test('converts various units to pixels', () {
        expect(jsRound(parseUnit('30mm')), 113, reason: '30mm is pixels');
        expect(jsRound(parseUnit('30cm')), 1134, reason: '30cm is pixels');
        expect(jsRound(parseUnit('30in')), 2880, reason: '30in is pixels');
        expect(jsRound(parseUnit('30pt')), 40, reason: '30pt is pixels');
        expect(jsRound(parseUnit('30pc')), 480, reason: '30pc is pixels');
        // Extra (port phase)
        expect(parseUnit('30em', 10), 300);
        expect(parseUnit('30'), 30);
      });
    });

    group('parsePreserveAspectRatioAttribute', () {
      test('correctly parses preserveAspectRatio values', () {
        var parsed = parsePreserveAspectRatioAttribute('none');
        expect(parsed.meetOrSlice, 'meet');
        expect(parsed.alignX, 'none');
        expect(parsed.alignY, 'none');

        parsed = parsePreserveAspectRatioAttribute('none slice');
        expect(parsed.meetOrSlice, 'slice');
        expect(parsed.alignX, 'none');
        expect(parsed.alignY, 'none');

        parsed = parsePreserveAspectRatioAttribute('XmidYmax meet');
        expect(parsed.meetOrSlice, 'meet');
        expect(parsed.alignX, 'mid');
        expect(parsed.alignY, 'max');

        parsed = parsePreserveAspectRatioAttribute('XmidYmin');
        expect(parsed.meetOrSlice, 'meet');
        expect(parsed.alignX, 'mid');
        expect(parsed.alignY, 'min');
      });
    });

    // Extra (port phase) case kept from the former aggregated
    // `test/util/misc/misc_test.dart`.
    test('colorPropToSVG / createSVGRect (port extra)', () {
      expect(colorPropToSVG('fill', 'rgba(255,0,0,0.5)'),
          'fill: rgb(255,0,0); fill-opacity: 0.5; ');
      expect(colorPropToSVG('fill', null), 'fill: none; ');
      expect(colorPropToSVG('stroke', 'red', false), 'stroke="rgb(255,0,0)" ');
      expect(
          createSVGRect(
              'red', TBBox(left: 1, top: 2, width: 3, height: 4.123456)),
          '<rect fill="rgb(255,0,0)"  x="1" y="2" width="3" height="4.1235"></rect>');
    });
  });
}
