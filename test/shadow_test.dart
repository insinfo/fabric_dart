// Port of fabric.js `src/Shadow.spec.ts`.
@TestOn('browser')
library;

import 'dart:convert';

import 'package:fabric_dart/src/config.dart';
import 'package:fabric_dart/src/shadow.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:test/test.dart';

import 'support/matchers.dart';

const Map<String, dynamic> REFERENCE_SHADOW_OBJECT = {
  'color': 'rgb(0,255,0)',
  'blur': 10,
  'offsetX': 20,
  'offsetY': 5,
};

String _filter(String dx, String dy, String color, String opacity) =>
    '<filter id="SVGID_0" y="-40%" height="180%" x="-40%" width="180%" >\n\t<feGaussianBlur in="SourceAlpha" stdDeviation="1"></feGaussianBlur>\n\t<feOffset dx="$dx" dy="$dy" result="oBlur" ></feOffset>\n\t<feFlood flood-color="$color" flood-opacity="$opacity"/>\n\t<feComposite in2="oBlur" operator="in" />\n\t<feMerge>\n\t\t<feMergeNode></feMergeNode>\n\t\t<feMergeNode in="SourceGraphic"></feMergeNode>\n\t</feMerge>\n</filter>\n';

void main() {
  group('Shadow', () {
    setUpAll(() {
      config.NUM_FRACTION_DIGITS = 2;
    });
    tearDownAll(() {
      config.NUM_FRACTION_DIGITS = 4;
    });

    test('fromObject', () async {
      final shadow = await Shadow.fromObject({'color': 'red', 'offsetX': 10});
      // Snapshot `Shadow > fromObject 1/2`: Shadow does not look like a
      // FabricObject (no `render`), so the raw own properties are snapshotted
      // and `includeDefaultValues: false` has no effect on the 2nd snapshot.
      Map<String, dynamic> snapshotOf(Shadow s) => objectSnapshot({
            for (final key in const [
              'affectStroke',
              'blur',
              'color',
              'id',
              'includeDefaultValues',
              'nonScaling',
              'offsetX',
              'offsetY',
            ])
              key: s.getProperty(key),
          });
      const expected = {
        'affectStroke': false,
        'blur': 0,
        'color': 'red',
        'id': 0,
        'includeDefaultValues': true,
        'nonScaling': false,
        'offsetX': 10,
        'offsetY': 0,
      };
      expect(snapshotOf(shadow), expected);
      expect(snapshotOf(shadow), expected);
    });

    test('constructor', () {
      final shadow = Shadow();
      expect(shadow, isA<Shadow>(), reason: 'should inherit from Shadow');
    });

    test('initializing with object', () {
      final shadow = Shadow(REFERENCE_SHADOW_OBJECT);
      expect(shadow.color, 'rgb(0,255,0)');
      expect(shadow.offsetX, 20);
      expect(shadow.offsetY, 5);
      expect(shadow.blur, 10);
    });

    const cases = <Map<String, Object>>[
      // old text-shadow definition - color offsetX offsetY blur
      {
        'input': 'rgba(0,0,255,0.5) 10px 20px 5px',
        'color': 'rgba(0,0,255,0.5)',
        'offsetX': 10,
        'offsetY': 20,
        'blur': 5,
      },
      {
        'input': 'rgb(0,0,255) 10px 20px ',
        'color': 'rgb(0,0,255)',
        'offsetX': 10,
        'offsetY': 20,
        'blur': 0,
      },
      {
        'input': '#00FF00 30 10 ',
        'color': '#00FF00',
        'offsetX': 30,
        'offsetY': 10,
        'blur': 0,
      },
      {
        'input': ' #FF0000 10px',
        'color': '#FF0000',
        'offsetX': 10,
        'offsetY': 0,
        'blur': 0,
      },
      {
        'input': '#000000',
        'color': '#000000',
        'offsetX': 0,
        'offsetY': 0,
        'blur': 0
      },
      // new text-shadow definition - offsetX offsetY blur color
      {
        'input': '10px 20px 5px rgba(0,0,255,0.5)',
        'color': 'rgba(0,0,255,0.5)',
        'offsetX': 10,
        'offsetY': 20,
        'blur': 5,
      },
      {
        'input': '10 20 5px #00FF00',
        'color': '#00FF00',
        'offsetX': 10,
        'offsetY': 20,
        'blur': 5,
      },
      {
        'input': '10px 20px rgb(0,0,255)',
        'color': 'rgb(0,0,255)',
        'offsetX': 10,
        'offsetY': 20,
        'blur': 0,
      },
      {
        'input': ' 10px #FF0000 ',
        'color': '#FF0000',
        'offsetX': 10,
        'offsetY': 0,
        'blur': 0,
      },
      {
        'input': '  #FF0000 ',
        'color': '#FF0000',
        'offsetX': 0,
        'offsetY': 0,
        'blur': 0
      },
      // empty string
      {
        'input': '',
        'color': 'rgb(0,0,0)',
        'offsetX': 0,
        'offsetY': 0,
        'blur': 0
      },
      // decimal and negative values
      {
        'input': '#FF0000 0.1px 0.1px 0.28px',
        'color': '#FF0000',
        'offsetX': 0.1,
        'offsetY': 0.1,
        'blur': 0.28,
      },
      {
        'input': 'rgba(0,0,255,0.5) -0.1px -0.1px 0.28px',
        'color': 'rgba(0,0,255,0.5)',
        'offsetX': -0.1,
        'offsetY': -0.1,
        'blur': 0.28,
      },
      {
        'input': 'rgba(0,0,255,0.5) -0.1 -0.1 0.77',
        'color': 'rgba(0,0,255,0.5)',
        'offsetX': -0.1,
        'offsetY': -0.1,
        'blur': 0.77,
      },
      {
        'input': 'rgba(0,0,255,0.5) 0.1 0.1 1',
        'color': 'rgba(0,0,255,0.5)',
        'offsetX': 0.1,
        'offsetY': 0.1,
        'blur': 1,
      },
    ];
    for (final c in cases) {
      test('initializing with string "${c['input']}"', () {
        final shadow = Shadow(c['input']);
        expect(shadow.color, c['color']);
        expect(shadow.offsetX, c['offsetX']);
        expect(shadow.offsetY, c['offsetY']);
        expect(shadow.blur, c['blur']);
      });
    }

    test('properties', () {
      final shadow = Shadow();
      expect(shadow.blur, 0);
      expect(shadow.color, 'rgb(0,0,0)');
      expect(shadow.offsetX, 0);
      expect(shadow.offsetY, 0);
    });

    test('toString', () {
      final shadow = Shadow();
      expect(shadow.toString(), '0px 0px 0px rgb(0,0,0)');
    });

    test('toObject', () {
      final object = Shadow().toObject();
      expect(
        jsonEncode(object),
        '{"color":"rgb(0,0,0)","blur":0,"offsetX":0,"offsetY":0,"affectStroke":false,"nonScaling":false,"type":"shadow"}',
      );
    });

    test('clone with affectStroke', () {
      final shadow = Shadow({'affectStroke': true, 'blur': 5});
      expect(shadow.toObject, isA<Function>());
      final object = shadow.toObject(),
          shadow2 = Shadow(object),
          object2 = shadow2.toObject();
      expect(shadow.affectStroke, shadow2.affectStroke);
      expect(object, equals(object2));
    });

    test('toObject without default value', () {
      final shadow = Shadow();
      shadow.includeDefaultValues = false;
      expect(jsonEncode(shadow.toObject()), '{"type":"shadow"}');
      shadow.color = 'red';
      expect(jsonEncode(shadow.toObject()), '{"color":"red","type":"shadow"}');
      shadow.offsetX = 15;
      expect(jsonEncode(shadow.toObject()),
          '{"color":"red","offsetX":15,"type":"shadow"}');
    });

    test('fromObject', () async {
      return Shadow.fromObject({'color': 'red', 'offsetX': 15}).then((shadow) {
        expect(shadow, isA<Shadow>());
      });
    });

    test('toSVG', () {
      final shadow = Shadow({
        'color': '#FF0000',
        'offsetX': 10,
        'offsetY': -10,
        'blur': 2,
      });
      final object = FabricObject({'fill': '#FF0000'});
      expect(shadow.toSVG(object),
          equalsSVG(_filter('10', '-10', 'rgb(255,0,0)', '1')));
      shadow.color = 'rgba(255,0,0,0.5)';
      expect(shadow.toSVG(object),
          equalsSVG(_filter('10', '-10', 'rgb(255,0,0)', '0.5')));
      shadow.color = '#000000';
      expect(shadow.toSVG(object),
          equalsSVG(_filter('10', '-10', 'rgb(0,0,0)', '1')));
    });

    test('toSVG with flipped object', () {
      final shadow = Shadow({
        'color': '#FF0000',
        'offsetX': 10,
        'offsetY': -10,
        'blur': 2,
      });
      final object =
          FabricObject({'fill': '#FF0000', 'flipX': true, 'flipY': true});
      expect(shadow.toSVG(object),
          equalsSVG(_filter('-10', '10', 'rgb(255,0,0)', '1')));
    });

    test('toSVG with rotated object', () {
      final shadow = Shadow({
        'color': '#FF0000',
        'offsetX': 10,
        'offsetY': 10,
        'blur': 2,
      });
      final object = FabricObject({'fill': '#FF0000', 'angle': 45});
      expect(shadow.toSVG(object),
          equalsSVG(_filter('14.14', '0', 'rgb(255,0,0)', '1')));
    });

    test('toSVG with rotated flipped object', () {
      final shadow = Shadow({
        'color': '#FF0000',
        'offsetX': 10,
        'offsetY': 10,
        'blur': 2,
      });
      final object =
          FabricObject({'fill': '#FF0000', 'angle': 45, 'flipX': true});
      expect(shadow.toSVG(object),
          equalsSVG(_filter('-14.14', '0', 'rgb(255,0,0)', '1')));
    });

    test('fromObject is a promise', () {
      final promise = Shadow.fromObject({});
      expect(promise.then, isNotNull);
      expect(promise, isA<Future<Shadow>>());
    });
  });
}
