// Port of fabric.js `src/parser/parseUseDirectives.test.ts`.
@TestOn('browser')
library;

import 'dart:js_interop';

import 'package:fabric_dart/src/parser/parse_use_directives.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

List<web.Element> _parse(String str) {
  final doc =
      web.DOMParser().parseFromString(str.trim().toJS, 'text/xml');
  parseUseDirectives(doc);
  final all = doc.documentElement!.getElementsByTagName('*');
  return [for (var i = 0; i < all.length; i++) all.item(i)!];
}

void main() {
  group('parseUseDirectives', () {
    test(
        'returns successful parse where use tag uses fill style prioritizing path tag when both tags have a style',
        () {
      final elements = _parse(
          '''<svg id="svg" viewBox="0 0 256 256" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink">
      <path id="heart" d="M10,30 A20,20,0,0,1,50,30 A20,20,0,0,1,90,30 Q90,60,50,90 Q10,60,10,30 Z"
        style="stroke:#000000;fill:#ff0000" />
      <use x="100" y="0" xlink:href="#heart" style="stroke-width:5.0;fill:#0000ff" />
      </svg>''');
      expect(elements[0].getAttribute('style'), contains('fill:#ff0000'));
      final style1 = elements[1].getAttribute('style');
      expect(style1, contains('fill:#ff0000'));
      expect(style1, contains('stroke-width:5.0'));
    });

    test(
        'returns successful parse where use tag uses fill style from itself when path tag empty',
        () {
      final elements = _parse(
          '''<svg id="svg" viewBox="0 0 256 256" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink">
      <path id="heart" d="M10,30 A20,20,0,0,1,50,30 A20,20,0,0,1,90,30 Q90,60,50,90 Q10,60,10,30 Z" />
      <use x="100" y="0" xlink:href="#heart" style="stroke-width:5.0;fill:#0000ff" />
      </svg>''');
      expect(elements[0].getAttribute('style'), isNull);
      final style1 = elements[1].getAttribute('style');
      expect(style1, contains('fill:#0000ff'));
      expect(style1, contains('stroke-width:5.0'));
    });

    test(
        'returns successful parse where use tag uses fill style from path when its style tag is empty',
        () {
      final elements = _parse(
          '''<svg id="svg" viewBox="0 0 256 256" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink">
      <path id="heart" d="M10,30 A20,20,0,0,1,50,30 A20,20,0,0,1,90,30 Q90,60,50,90 Q10,60,10,30 Z"
        style="stroke:#000000;fill:#ff0000" />
      <use x="100" y="0" xlink:href="#heart" />
      </svg>''');
      expect(elements[0].getAttribute('style'), contains('fill:#ff0000'));
      expect(elements[1].getAttribute('style'), contains('fill:#ff0000'));
    });

    test('correctly merge styles tags considering attributes', () {
      final elements = _parse(
          '''<svg id="svg" viewBox="0 0 256 256" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink">
      <path fill="red" id="heart" d="M10,30 A20,20,0,0,1,50,30 A20,20,0,0,1,90,30 Q90,60,50,90 Q10,60,10,30 Z" />
      <use x="100" y="0" xlink:href="#heart" style="stroke:#000000;fill:green" />
      </svg>''');
      expect(elements[1].getAttribute('style'), contains('fill:red'));
    });

    test('Will not override existing attributes', () {
      final elements = _parse(
          '''<svg id="svg" viewBox="0 0 256 256" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink">
      <path fill="yellow" id="heart" d="M10,30 A20,20,0,0,1,50,30 A20,20,0,0,1,90,30 Q90,60,50,90 Q10,60,10,30 Z" />
      <use x="100" y="0" xlink:href="#heart" fill="blue" />
      </svg>''');
      expect(elements[1].getAttribute('fill'), 'yellow');
    });
  });
}
