// Port of fabric.js `src/gradient/Gradient.spec.ts`.
@TestOn('browser')
library;

import 'dart:js_interop';

import 'package:fabric_dart/src/class_registry.dart';
import 'package:fabric_dart/src/gradient/gradient.dart';
import 'package:fabric_dart/src/gradient/typedefs.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

import '../support/matchers.dart';

/// Local copy of `test/utils.ts#createSVGElement`.
web.Element createSVGElement(String tag,
    [Map<String, Object> attrs = const {}]) {
  final el = web.document.createElementNS('http://www.w3.org/2000/svg', tag);
  attrs.forEach((key, value) => el.setAttribute(key, '$value'));
  return el;
}

Gradient createLinearGradient([String units = 'pixels', String? id]) {
  return Gradient({
    'type': 'linear',
    'id': id,
    'gradientUnits': units,
    'coords': {'x1': 0, 'y1': 10, 'x2': 100, 'y2': 200},
    'colorStops': [
      {'offset': 0, 'color': 'rgba(255,0,0,0)'},
      {'offset': 1, 'color': 'green'},
    ],
  });
}

Gradient createRadialGradient([String units = 'pixels']) {
  return Gradient({
    'type': 'radial',
    'gradientUnits': units,
    'coords': {'x1': 0, 'y1': 10, 'x2': 100, 'y2': 200, 'r1': 0, 'r2': 50},
    'colorStops': [
      {'offset': 0, 'color': 'red'},
      {'offset': 1, 'color': 'rgba(0,255,0,0)'},
    ],
  });
}

Gradient _radial(double r1, double r2) => Gradient({
      'type': 'radial',
      'coords': {'x1': 0, 'y1': 10, 'x2': 100, 'y2': 200, 'r1': r1, 'r2': r2},
      'colorStops': [
        {'offset': 0, 'color': 'red'},
        {'offset': 1, 'color': 'rgba(0,255,0,0)'},
      ],
    });

const SVG_LINEAR =
    '<linearGradient id="SVGID" gradientUnits="userSpaceOnUse" gradientTransform="matrix(1 0 0 1 -50 -50)"  x1="0" y1="10" x2="100" y2="200">\n<stop offset="0%" style="stop-color:rgba(255,0,0,0);"/>\n<stop offset="100%" style="stop-color:green;"/>\n</linearGradient>\n';
const SVG_RADIAL =
    '<radialGradient id="SVGID" gradientUnits="userSpaceOnUse" gradientTransform="matrix(1 0 0 1 -50 -50)"  cx="100" cy="200" r="50" fx="0" fy="10">\n<stop offset="0%" style="stop-color:red;"/>\n<stop offset="100%" style="stop-color:rgba(0,255,0,0);"/>\n</radialGradient>\n';
const SVG_INTERNALRADIUS =
    '<radialGradient id="SVGID" gradientUnits="userSpaceOnUse" gradientTransform="matrix(1 0 0 1 -50 -50)"  cx="100" cy="200" r="50" fx="0" fy="10">\n<stop offset="20%" style="stop-color:red;"/>\n<stop offset="100%" style="stop-color:rgba(0,255,0,0);"/>\n</radialGradient>\n';
const SVG_SWAPPED =
    '<radialGradient id="SVGID" gradientUnits="userSpaceOnUse" gradientTransform="matrix(1 0 0 1 -50 -50)"  cx="0" cy="10" r="50" fx="100" fy="200">\n<stop offset="20%" style="stop-color:rgba(0,255,0,0);"/>\n<stop offset="100%" style="stop-color:red;"/>\n</radialGradient>\n';
const SVG_LINEAR_PERCENTAGE =
    '<linearGradient id="SVGID" gradientUnits="objectBoundingBox" gradientTransform="matrix(1 0 0 1 0 0)"  x1="0" y1="10" x2="100" y2="200">\n<stop offset="0%" style="stop-color:rgba(255,0,0,0);"/>\n<stop offset="100%" style="stop-color:green;"/>\n</linearGradient>\n';
const SVG_RADIAL_PERCENTAGE =
    '<radialGradient id="SVGID" gradientUnits="objectBoundingBox" gradientTransform="matrix(1 0 0 1 0 0)"  cx="100" cy="200" r="50" fx="0" fy="10">\n<stop offset="0%" style="stop-color:red;"/>\n<stop offset="100%" style="stop-color:rgba(0,255,0,0);"/>\n</radialGradient>\n';

Gradient fromElement(web.Element gradientDef, FabricObject obj,
    [Map<String, dynamic> options = const {}]) {
  return Gradient.fromElement(gradientDef, obj, {
    'width': 0,
    'height': 0,
    'viewBoxHeight': 0,
    'viewBoxWidth': 0,
    'opacity': 1,
    ...options,
  });
}

web.Element _stopsGradient(String tag, [Map<String, Object> attrs = const {}]) {
  final element = createSVGElement(tag, attrs);
  element.appendChild(
      createSVGElement('stop', {'offset': '0%', 'stop-color': 'white'}));
  element.appendChild(createSVGElement('stop', {
    'offset': '100%',
    'stop-color': 'black',
    'stop-opacity': 0,
  }));
  return element;
}

web.Element _styledStops(String tag) {
  final element = createSVGElement(tag);
  element.appendChild(createSVGElement('stop', {
    'offset': '0%',
    'stop-color': '',
    'stop-opacity': '',
  }));
  element.appendChild(createSVGElement('stop', {
    'offset': '0.5',
    'style': 'stop-color: black; stop-opacity:;',
    'stop-color': 'white',
  }));
  element.appendChild(createSVGElement('stop', {
    'offset': '75%',
    'style': 'stop-color:; stop-opacity:;',
    'stop-opacity': '0.9',
    'stop-color': 'blue',
  }));
  element.appendChild(createSVGElement('stop', {
    'offset': '100%',
    'style': 'stop-color: red; stop-opacity: 0.5;',
    'stop-opacity': '0.9',
  }));
  return element;
}

FabricObject obj100() => FabricObject({'width': 100, 'height': 100});

void main() {
  group('Gradient', () {
    test('constructor', () {
      expect(createLinearGradient(), isA<Gradient>());
      expect(createRadialGradient(), isA<Gradient>());
    });

    test('properties linearGradient', () {
      final gradient = createLinearGradient();
      expect(gradient.coords['x1'], 0);
      expect(gradient.coords['y1'], 10);
      expect(gradient.coords['x2'], 100);
      expect(gradient.coords['y2'], 200);
      expect(gradient.type, 'linear');
      expect(gradient.colorStops[0].offset, 0);
      expect(gradient.colorStops[0].color, 'rgba(255,0,0,0)');
      expect(gradient.colorStops[1].offset, 1);
      expect(gradient.colorStops[1].color, 'green');
    });

    group('SVG exports', () {
      test('toSVG linear', () {
        expect(createLinearGradient().toSVG(obj100()), equalsSVG(SVG_LINEAR));
      });
      test('toSVG radial', () {
        expect(createRadialGradient().toSVG(obj100()), equalsSVG(SVG_RADIAL));
      });
      test('toSVG linear sanitizes coord injection', () {
        const bad = '0" /><script>alert(1)</script>';
        final gradient = Gradient({
          'type': 'linear',
          'coords': {'x1': bad, 'y1': bad, 'x2': bad, 'y2': bad},
          'colorStops': [
            {'offset': 0, 'color': 'rgba(255,0,0,0)'},
            {'offset': 1, 'color': 'green'},
          ],
        });
        expect(gradient.toSVG(obj100()), isNot(contains('<script>')));
      });
      test('toSVG radial sanitizes coord injection', () {
        const bad = '0" /><script>alert(1)</script>';
        final gradient = Gradient({
          'type': 'radial',
          'coords': {
            'x1': bad,
            'y1': bad,
            'x2': bad,
            'y2': bad,
            'r1': bad,
            'r2': '50" /><script>alert(1)</script>',
          },
          'colorStops': [
            {'offset': 0, 'color': 'red'},
            {'offset': 1, 'color': 'rgba(0,255,0,0)'},
          ],
        });
        expect(gradient.toSVG(obj100()), isNot(contains('<script>')));
      });
      test('toSVG radial with r1 > 0', () {
        expect(_radial(10, 50).toSVG(obj100()), equalsSVG(SVG_INTERNALRADIUS));
      });
      test('toSVG radial with r1 > 0 swapped', () {
        final gradient = _radial(50, 10);
        final before = gradient.colorStops.map((c) => c.toMap()).toList();
        expect(gradient.toSVG(obj100()), equalsSVG(SVG_SWAPPED));
        expect(gradient.toSVG(obj100()), equalsSVG(SVG_SWAPPED));
        expect(gradient.colorStops.map((c) => c.toMap()).toList(), before);
      });
      test('toSVG linear objectBoundingBox', () {
        expect(createLinearGradient('percentage').toSVG(obj100()),
            equalsSVG(SVG_LINEAR_PERCENTAGE));
      });
      test('toSVG radial objectBoundingBox', () {
        expect(createRadialGradient('percentage').toSVG(obj100()),
            equalsSVG(SVG_RADIAL_PERCENTAGE));
      });
      test('toSVG preserves safe modern CSS stop colors', () {
        final svg = Gradient({
          'type': 'linear',
          'colorStops': [
            {'offset': 0, 'color': 'currentColor'},
            {'offset': 0.5, 'color': 'var(--theme-primary)'},
            {'offset': 1, 'color': 'oklch(62% 0.25 29)'},
          ],
        }).toSVG(obj100());
        expect(svg, contains('style="stop-color:currentColor;"'));
        expect(svg, contains('style="stop-color:var(--theme-primary);"'));
        expect(svg, contains('style="stop-color:oklch(62% 0.25 29);"'));
      });
      test('toSVG escapes safe stop colors in XML attributes', () {
        final svg = Gradient({
          'type': 'linear',
          'colorStops': [
            {'offset': 0, 'color': 'red&blue'},
          ],
        }).toSVG(obj100());
        expect(svg, contains('style="stop-color:red&amp;blue;"'));
      });
    });

    test('properties radialGradient', () {
      final gradient = createRadialGradient();
      expect(gradient.coords['r1'], 0);
      expect(gradient.coords['r2'], 50);
      expect(gradient.type, 'radial');
      expect(gradient.colorStops[0].color, 'red');
      expect(gradient.colorStops[1].color, 'rgba(0,255,0,0)');
    });

    test('toObject linearGradient', () {
      final gradient = createLinearGradient();
      gradient.gradientTransform = [1, 0, 0, 1, 50, 50];
      final object = gradient.toObject();
      expect(object['coords'], equals(gradient.coords));
      expect(identical(object['coords'], gradient.coords), false);
      expect(object['gradientUnits'], gradient.gradientUnits);
      expect(object['type'], gradient.type);
      expect(object['gradientTransform'], equals(gradient.gradientTransform));
      expect(identical(object['gradientTransform'], gradient.gradientTransform),
          false);
      expect(object['colorStops'],
          equals(gradient.colorStops.map((c) => c.toMap()).toList()));
    });

    test('toObject with custom props', () {
      final gradient = createLinearGradient('pixels', 'myId');
      final object = gradient.toObject(['id']);
      expect(object['id'], matches(RegExp(r'^myId_\d+$')));
    });

    test('toLive', () {
      final canvas =
          web.document.createElement('canvas') as web.HTMLCanvasElement;
      final ctx = canvas.getContext('2d') as web.CanvasRenderingContext2D;
      expect(
          createLinearGradient().toLive(ctx).isA<web.CanvasGradient>(), true);
      expect(
          createRadialGradient().toLive(ctx).isA<web.CanvasGradient>(), true);
    });

    test('registered in class registry', () {
      expect(classRegistry.getClass('gradient').type, Gradient.classType);
      expect(classRegistry.getClass('linear').type, Gradient.classType);
      expect(classRegistry.getClass('radial').type, Gradient.classType);
    });

    test('fromElement linearGradient', () {
      final gradient = fromElement(
          _stopsGradient('linearGradient'), obj100(), {'opacity': ''});
      expect(gradient.type, 'linear');
      expect(gradient.coords['x1'], 0);
      expect(gradient.coords['y1'], 0);
      expect(gradient.coords['x2'], 1);
      expect(gradient.coords['y2'], 0);
      expect(gradient.gradientUnits, 'percentage');
      expect(gradient.colorStops[0].offset, 1);
      expect(gradient.colorStops[1].offset, 0);
      expect(gradient.colorStops[0].color, 'rgba(0,0,0,0)');
      expect(gradient.colorStops[1].color, 'rgba(255,255,255,1)');
    });

    test(
        'fromElement linearGradient with floats percentage - objectBoundingBox',
        () {
      final gradient = fromElement(
        _stopsGradient('linearGradient', {
          'gradientUnits': 'objectBoundingBox',
          'x1': '10%',
          'y1': '0.2%',
          'x2': 200,
          'y2': '20%',
        }),
        FabricObject({'width': 200, 'height': 200}),
        {'opacity': ''},
      );
      expect(gradient.coords['x1'], 0.1);
      expect(gradient.coords['y1'], 0.002);
      expect(gradient.coords['x2'], 200);
      expect(gradient.coords['y2'], 0.2);
      expect(gradient.gradientUnits, 'percentage');
    });

    test('fromElement linearGradient with floats percentage - userSpaceOnUse',
        () {
      final gradient = fromElement(
        _stopsGradient('linearGradient', {
          'gradientUnits': 'userSpaceOnUse',
          'x1': '10%',
          'y1': '0.2%',
          'x2': 200,
          'y2': '20%',
        }),
        FabricObject({'left': 10, 'top': 15, 'width': 200, 'height': 200}),
        {'opacity': '', 'viewBoxWidth': 400, 'viewBoxHeight': 300},
      );
      expect(gradient.gradientUnits, 'pixels');
      expect(gradient.offsetX, -10);
      expect(gradient.offsetY, -15);
      expect(gradient.coords['x1'], 40);
      expect(gradient.coords['y1'], 0.6);
      expect(gradient.coords['x2'], 200);
      expect(gradient.coords['y2'], 60);
    });

    test('fromElement linearGradient with Infinity', () {
      final gradient = fromElement(
        _stopsGradient('linearGradient', {
          'x1': '-Infinity',
          'x2': 'Infinity',
          'y1': 'Infinity',
          'y2': '-Infinity',
        }),
        FabricObject({'width': 100, 'height': 300, 'top': 20, 'left': 30}),
        {'opacity': ''},
      );
      expect(gradient.coords['x1'], 0);
      expect(gradient.coords['y1'], 1);
      expect(gradient.coords['x2'], 1);
      expect(gradient.coords['y2'], 0);
      expect(gradient.colorStops[0].color, 'rgba(0,0,0,0)');
      expect(gradient.colorStops[1].color, 'rgba(255,255,255,1)');
    });

    test('fromElement without stop', () {
      final element = createSVGElement('linearGradient');
      element.appendChild(createSVGElement('stop', {'stop-color': 'white'}));
      element.appendChild(createSVGElement('stop', {
        'offset': '100%',
        'stop-color': 'black',
        'stop-opacity': 0,
      }));
      final gradient = fromElement(element, obj100(), {'opacity': ''});
      expect(gradient.colorStops[0].offset, 1);
      expect(gradient.colorStops[1].offset, 0);
    });

    test('fromElement with x1,x2,y1,2 linear', () {
      final element = createSVGElement('linearGradient',
          {'x1': '30%', 'x2': '20%', 'y1': '0.1', 'y2': 'Infinity'});
      for (final o in [
        FabricObject({'width': 200, 'height': 200}),
        FabricObject({'width': 200, 'height': 200, 'top': 50, 'left': 10}),
      ]) {
        final gradient = fromElement(element, o, {'opacity': ''});
        expect(gradient.coords['x1'], 0.3);
        expect(gradient.coords['y1'], 0.1);
        expect(gradient.coords['x2'], 0.2);
        expect(gradient.coords['y2'], 1);
      }
    });

    test('fromElement with x1,x2,y1,2 radial', () {
      final element = createSVGElement('radialGradient',
          {'fx': '30%', 'fy': '20%', 'cx': '0.1', 'cy': 1, 'r': '100%'});
      for (final o in [
        FabricObject({'width': 200, 'height': 200}),
        FabricObject({'width': 200, 'height': 200, 'top': 10, 'left': 10}),
      ]) {
        final coords = fromElement(element, o, {'opacity': ''}).coords;
        expect(coords['x1'], 0.3);
        expect(coords['y1'], 0.2);
        expect(coords['x2'], 0.1);
        expect(coords['y2'], 1);
        expect(coords['r1'], 0);
        expect(coords['r2'], 1);
      }
    });

    test('fromElement with x1,x2,y1,2 radial userSpaceOnUse', () {
      final element = createSVGElement('radialGradient', {
        'fx': 30,
        'fy': 20,
        'cx': 15,
        'cy': 18,
        'r': 100,
        'gradientUnits': 'userSpaceOnUse',
      });
      for (final o in [
        FabricObject({'width': 200, 'height': 200}),
        FabricObject({'width': 200, 'height': 200, 'top': 50, 'left': 60}),
      ]) {
        final coords = fromElement(element, o, {'opacity': ''}).coords;
        expect(coords['x1'], 30);
        expect(coords['y1'], 20);
        expect(coords['x2'], 15);
        expect(coords['y2'], 18);
        expect(coords['r1'], 0);
        expect(coords['r2'], 100);
      }
    });

    test('fromElement with x1,x2,y1,2 linear userSpaceOnUse', () {
      final element = createSVGElement('linearGradient', {
        'x1': 30,
        'y1': 20,
        'x2': 15,
        'y2': 18,
        'gradientUnits': 'userSpaceOnUse',
      });
      for (final o in [
        FabricObject({'width': 200, 'height': 200}),
        FabricObject({'width': 200, 'height': 200, 'top': 40, 'left': 40}),
      ]) {
        final coords = fromElement(element, o, {'opacity': ''}).coords;
        expect(coords['x1'], 30);
        expect(coords['y1'], 20);
        expect(coords['x2'], 15);
        expect(coords['y2'], 18);
      }
    });

    test('fromElement radialGradient defaults', () {
      final element = createSVGElement('radialGradient');
      element.appendChild(
          createSVGElement('stop', {'offset': '0%', 'stop-color': 'white'}));
      element.appendChild(
          createSVGElement('stop', {'offset': '100%', 'stop-color': 'black'}));
      final gradient = fromElement(element, obj100());
      expect(gradient.coords['x1'], 0.5);
      expect(gradient.coords['y1'], 0.5);
      expect(gradient.coords['x2'], 0.5);
      expect(gradient.coords['y2'], 0.5);
      expect(gradient.coords['r1'], 0);
      expect(gradient.coords['r2'], 0.5);
      expect(gradient.colorStops[0].offset, 1);
      expect(gradient.colorStops[1].offset, 0);
      expect(gradient.colorStops[0].color, 'rgba(0,0,0,1)');
      expect(gradient.colorStops[1].color, 'rgba(255,255,255,1)');
    });

    test('fromElement radialGradient with transform', () {
      final element = createSVGElement('radialGradient', {
        'gradientTransform':
            'matrix(3.321 -0.6998 0.4077 1.9347 -440.9168 -408.0598)',
      });
      element.appendChild(
          createSVGElement('stop', {'offset': '0%', 'stop-color': 'white'}));
      final gradient = fromElement(element, obj100());
      expect(gradient.gradientTransform,
          [3.321, -0.6998, 0.4077, 1.9347, -440.9168, -408.0598]);
    });

    for (final tag in ['linearGradient', 'radialGradient']) {
      test('fromElement $tag colorStop attributes/styles', () {
        final gradient =
            fromElement(_styledStops(tag), obj100(), {'opacity': ''});
        expect(gradient.colorStops.map((c) => c.offset).toList(),
            [1, 0.75, 0.5, 0]);
        expect(gradient.colorStops.map((c) => c.color).toList(), [
          'rgba(255,0,0,0.5)',
          'rgba(0,0,255,0.9)',
          'rgba(0,0,0,1)',
          'rgba(0,0,0,1)',
        ]);
      });
    }

    group('Attribute injection', () {
      test('id injection', () {
        final svg = Gradient({'id': 'malicious"><script>'}).toSVG(obj100());
        expect(svg, contains('id="SVGID_malicious&quot;&gt;&lt;script&gt;'));
      });
      test('stop color HTML injection', () {
        final svg = Gradient({
          'colorStops': [
            {'offset': 0, 'color': 'red"><img src="x" onerror="alert(1)">'},
          ],
        }).toSVG(obj100());
        expect(svg, isNot(contains('<img')));
        expect(svg, isNot(contains('onerror=')));
        expect(svg, contains('style="stop-color:rgba(0,0,0,1);"'));
      });
      test('stop color CSS declaration injection', () {
        final svg = Gradient({
          'colorStops': [
            {'offset': 0, 'color': 'red;stop-opacity:0'},
          ],
        }).toSVG(obj100());
        expect(svg, isNot(contains('stop-opacity:0')));
        expect(svg, contains('style="stop-color:rgba(0,0,0,1);"'));
      });
      test('stop color rejects url-based payloads', () {
        final svg = Gradient({
          'colorStops': [
            {'offset': 0, 'color': 'url(javascript:alert(1))'},
          ],
        }).toSVG(obj100());
        expect(svg, isNot(contains('javascript:')));
        expect(svg, contains('style="stop-color:rgba(0,0,0,1);"'));
      });
    });

    test('ColorStop typedef', () {
      expect(ColorStop(color: 'red', offset: 0).toMap(),
          {'offset': 0, 'color': 'red'});
      // keep the js_interop import used
      expect(''.toJS.isA<JSString>(), true);
    });
  });
}
