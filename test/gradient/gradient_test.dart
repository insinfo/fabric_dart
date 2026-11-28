// Port of fabric.js `src/gradient/Gradient.spec.ts`.
@TestOn('browser')
library;

import 'dart:convert';

import 'package:fabric_dart/src/canvas/static_canvas.dart';
import 'package:fabric_dart/src/class_registry.dart';
import 'package:fabric_dart/src/gradient/gradient.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

import '../support/matchers.dart';
import '../support/utils.dart';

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

Gradient createRadialGradientWithInternalRadius() {
  return Gradient({
    'type': 'radial',
    'coords': {'x1': 0, 'y1': 10, 'x2': 100, 'y2': 200, 'r1': 10, 'r2': 50},
    'colorStops': [
      {'offset': 0, 'color': 'red'},
      {'offset': 1, 'color': 'rgba(0,255,0,0)'},
    ],
  });
}

Gradient createRadialGradientSwapped() {
  return Gradient({
    'type': 'radial',
    'coords': {'x1': 0, 'y1': 10, 'x2': 100, 'y2': 200, 'r1': 50, 'r2': 10},
    'colorStops': [
      {'offset': 0, 'color': 'red'},
      {'offset': 1, 'color': 'rgba(0,255,0,0)'},
    ],
  });
}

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

/// `<tag>` with the white→transparent black stops used by several cases.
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

/// The four stops of the "colorStop attributes/styles" cases.
web.Element _styledStops(String tag) {
  final stop1 = createSVGElement('stop', {
    'offset': '0%',
    'stop-color': '',
    'stop-opacity': '',
  });
  final stop2 = createSVGElement('stop', {
    'offset': '0.5',
    'style': 'stop-color: black; stop-opacity:;',
    'stop-color': 'white',
  });
  final stop3 = createSVGElement('stop', {
    'offset': '75%',
    'style': 'stop-color:; stop-opacity:;',
    'stop-opacity': '0.9',
    'stop-color': 'blue',
  });
  final stop4 = createSVGElement('stop', {
    'offset': '100%',
    'style': 'stop-color: red; stop-opacity: 0.5;',
    'stop-opacity': '0.9',
  });
  final element = createSVGElement(tag);
  element.appendChild(stop1);
  element.appendChild(stop2);
  element.appendChild(stop3);
  element.appendChild(stop4);
  return element;
}

String _stopsJson(Gradient g) =>
    jsonEncode(g.colorStops.map((c) => c.toMap()).toList());

void main() {
  group('Gradient', () {
    test('constructor linearGradient', () {
      final gradient = createLinearGradient();
      expect(gradient, isA<Gradient>());
    });

    test('constructor radialGradient', () {
      final gradient = createRadialGradient();
      expect(gradient, isA<Gradient>());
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

    test('toSVG', () {
      final gradient = createLinearGradient();
      expect(gradient.toSVG, isNotNull, reason: 'toSVG function exists');
    });

    group('SVG exports', () {
      test('toSVG linear', () {
        final gradient = createLinearGradient();
        final baseObj = FabricObject({'width': 100, 'height': 100});
        expect(gradient.toSVG(baseObj), equalsSVG(SVG_LINEAR));
      });

      test('toSVG radial', () {
        final gradient = createRadialGradient();
        final baseObj = FabricObject({'width': 100, 'height': 100});
        expect(gradient.toSVG(baseObj), equalsSVG(SVG_RADIAL));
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
        final baseObj = FabricObject({'width': 100, 'height': 100});
        final svg = gradient.toSVG(baseObj);
        expect(svg, isNot(contains('<script>')));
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
        final baseObj = FabricObject({'width': 100, 'height': 100});
        final svg = gradient.toSVG(baseObj);
        expect(svg, isNot(contains('<script>')));
      });

      test('toSVG radial with r1 > 0', () {
        final gradient = createRadialGradientWithInternalRadius();
        final obj = FabricObject({'width': 100, 'height': 100});
        expect(gradient.toSVG(obj), equalsSVG(SVG_INTERNALRADIUS));
      });

      test('toSVG radial with r1 > 0 swapped', () {
        final gradient = createRadialGradientSwapped();
        final obj = FabricObject({'width': 100, 'height': 100});
        final gradientColorStops = _stopsJson(gradient);
        expect(gradient.toSVG(obj), equalsSVG(SVG_SWAPPED),
            reason: 'it exports as expected');
        final gradientColorStopsAfterExport = _stopsJson(gradient);
        expect(gradient.toSVG(obj), equalsSVG(SVG_SWAPPED),
            reason: 'it exports as expected a second time');
        expect(gradientColorStops, gradientColorStopsAfterExport,
            reason: 'colorstops do not change');
      });

      test('toSVG linear objectBoundingBox', () {
        final gradient = createLinearGradient('percentage');
        final obj = FabricObject({'width': 100, 'height': 100});
        expect(gradient.toSVG(obj), equalsSVG(SVG_LINEAR_PERCENTAGE));
      });

      test('toSVG radial objectBoundingBox', () {
        final gradient = createRadialGradient('percentage');
        final obj = FabricObject({'width': 100, 'height': 100});
        expect(gradient.toSVG(obj), equalsSVG(SVG_RADIAL_PERCENTAGE));
      });

      test('toSVG preserves safe modern CSS stop colors', () {
        final gradient = Gradient({
          'type': 'linear',
          'colorStops': [
            {'offset': 0, 'color': 'currentColor'},
            {'offset': 0.5, 'color': 'var(--theme-primary)'},
            {'offset': 1, 'color': 'oklch(62% 0.25 29)'},
          ],
        });
        final obj = FabricObject({'width': 100, 'height': 100});
        final svg = gradient.toSVG(obj);
        expect(svg, contains('style="stop-color:currentColor;"'));
        expect(svg, contains('style="stop-color:var(--theme-primary);"'));
        expect(svg, contains('style="stop-color:oklch(62% 0.25 29);"'));
      });

      test('toSVG escapes safe stop colors in XML attributes', () {
        final gradient = Gradient({
          'type': 'linear',
          'colorStops': [
            {'offset': 0, 'color': 'red&blue'},
          ],
        });
        final obj = FabricObject({'width': 100, 'height': 100});
        final svg = gradient.toSVG(obj);
        expect(svg, contains('style="stop-color:red&amp;blue;"'));
      });
    });

    test('properties radialGradient', () {
      final gradient = createRadialGradient();
      expect(gradient.coords['x1'], 0);
      expect(gradient.coords['y1'], 10);
      expect(gradient.coords['x2'], 100);
      expect(gradient.coords['y2'], 200);
      expect(gradient.coords['r1'], 0);
      expect(gradient.coords['r2'], 50);
      expect(gradient.type, 'radial');
      expect(gradient.colorStops[0].offset, 0);
      expect(gradient.colorStops[0].color, 'red');
      expect(gradient.colorStops[1].offset, 1);
      expect(gradient.colorStops[1].color, 'rgba(0,255,0,0)');
    });

    test('toObject linearGradient', () {
      final gradient = createLinearGradient();
      gradient.gradientTransform = [1, 0, 0, 1, 50, 50];
      expect(gradient.toObject, isA<Function>());
      final object = gradient.toObject();
      expect(object['coords'], equals(gradient.coords));
      expect(identical(object['coords'], gradient.coords), isFalse,
          reason: 'coords are not referenced');
      expect(object['gradientUnits'], gradient.gradientUnits);
      expect(object['type'], gradient.type);
      expect(object['gradientTransform'], equals(gradient.gradientTransform));
      expect(identical(object['gradientTransform'], gradient.gradientTransform),
          isFalse,
          reason: 'matrix is not referenced');
      expect(object['colorStops'],
          equals(gradient.colorStops.map((c) => c.toMap()).toList()));
      expect(identical(object['colorStops'], gradient.colorStops), isFalse,
          reason: 'colorStops are not referenced');
    });

    test('toObject with custom props', () {
      final gradient = createLinearGradient('pixels', 'myId');
      final object = gradient.toObject(['id']);
      expect(object['id'], matches(RegExp(r'^myId_\d+$')));
    });

    test('toObject radialGradient', () {
      final gradient = createRadialGradient();
      final object = gradient.toObject();
      expect(object['coords'], equals(gradient.coords));
      expect(identical(object['coords'], gradient.coords), isFalse);
      expect(object['type'], gradient.type);
      expect(identical(object['colorStops'], gradient.colorStops), isFalse);
      expect(object['colorStops'],
          equals(gradient.colorStops.map((c) => c.toMap()).toList()));
    });

    test('toLive linearGradient', () {
      final canvas = StaticCanvas(null, {'enableRetinaScaling': false});
      final gradient = createLinearGradient();
      final gradientHTML =
          canvas.contextContainer!.createLinearGradient(0, 0, 1, 1);
      expect(gradient.toLive, isNotNull);
      final gradientCtx = gradient.toLive(canvas.contextContainer!);
      expect(gradientCtx.toString(), gradientHTML.toString(),
          reason: 'The type match');
    });

    test('toLive radialGradient', () {
      final canvas = StaticCanvas(null, {'enableRetinaScaling': false});
      final gradient = createRadialGradient();
      final gradientHTML =
          canvas.contextContainer!.createRadialGradient(0, 0, 1, 1, 2, 2);
      final gradientCtx = gradient.toLive(canvas.contextContainer!);
      expect(gradientCtx.toString(), gradientHTML.toString(),
          reason: 'is a gradient for canvas radial');
    });

    test('registered in class registry', () {
      // PORT NOTE: the Dart registry stores a FabricClassEntry instead of the
      // class itself; compare the entry's type and static tear-offs.
      for (final key in ['gradient', 'linear', 'radial']) {
        final entry = classRegistry.getClass(key);
        expect(entry.type, Gradient.classType);
        expect(entry.fromObject, Gradient.fromObject);
        expect(entry.create, Gradient.new);
      }
    });

    test('fromElement linearGradient', () {
      expect(Gradient.fromElement, isA<Function>());
      final element = _stopsGradient('linearGradient');
      final object = FabricObject({'width': 100, 'height': 100});
      final gradient = fromElement(element, object, {'opacity': ''});
      expect(gradient, isA<Gradient>());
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
      final element = _stopsGradient('linearGradient', {
        'gradientUnits': 'objectBoundingBox',
        'x1': '10%',
        'y1': '0.2%',
        'x2': 200,
        'y2': '20%',
      });
      final object = FabricObject({'width': 200, 'height': 200});
      final gradient = fromElement(element, object, {'opacity': ''});
      expect(gradient, isA<Gradient>());
      expect(gradient.coords['x1'], 0.1);
      expect(gradient.coords['y1'], 0.002);
      expect(gradient.coords['x2'], 200);
      expect(gradient.coords['y2'], 0.2);
      expect(gradient.gradientUnits, 'percentage');
    });

    test('fromElement linearGradient with floats percentage - userSpaceOnUse',
        () {
      final element = _stopsGradient('linearGradient', {
        'gradientUnits': 'userSpaceOnUse',
        'x1': '10%',
        'y1': '0.2%',
        'x2': 200,
        'y2': '20%',
      });
      final object =
          FabricObject({'left': 10, 'top': 15, 'width': 200, 'height': 200});
      final gradient = fromElement(element, object,
          {'opacity': '', 'viewBoxWidth': 400, 'viewBoxHeight': 300});
      expect(gradient, isA<Gradient>());
      expect(gradient.gradientUnits, 'pixels');
      expect(gradient.offsetX, -10);
      expect(gradient.offsetY, -15);
      expect(gradient.coords['x1'], 40);
      expect(gradient.coords['y1'], 0.6);
      expect(gradient.coords['x2'], 200);
      expect(gradient.coords['y2'], 60);
    });

    test('fromElement linearGradient with Infinity', () {
      final element = _stopsGradient('linearGradient', {
        'x1': '-Infinity',
        'x2': 'Infinity',
        'y1': 'Infinity',
        'y2': '-Infinity',
      });
      final object =
          FabricObject({'width': 100, 'height': 300, 'top': 20, 'left': 30});
      final gradient = fromElement(element, object, {'opacity': ''});
      expect(gradient, isA<Gradient>());
      expect(gradient.coords['x1'], 0);
      expect(gradient.coords['y1'], 1);
      expect(gradient.coords['x2'], 1);
      expect(gradient.coords['y2'], 0);
      expect(gradient.colorStops[0].offset, 1);
      expect(gradient.colorStops[1].offset, 0);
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
      final object = FabricObject({'width': 100, 'height': 100});
      final gradient = fromElement(element, object, {'opacity': ''});
      expect(gradient, isA<Gradient>());
      expect(gradient.colorStops[0].offset, 1);
      expect(gradient.colorStops[1].offset, 0);
    });

    group('fromElement with x1,x2,y1,2 linear', () {
      final element = createSVGElement('linearGradient',
          {'x1': '30%', 'x2': '20%', 'y1': '0.1', 'y2': 'Infinity'});

      // TS asserts these in the describe body (collection time).
      setUpAll(() {
        final object = FabricObject({'width': 200, 'height': 200});
        final gradient = fromElement(element, object, {'opacity': ''});
        expect(gradient.coords['x1'], 0.3);
        expect(gradient.coords['y1'], 0.1);
        expect(gradient.coords['x2'], 0.2);
        expect(gradient.coords['y2'], 1);
      });

      test('top and left do not change the output', () {
        final object =
            FabricObject({'width': 200, 'height': 200, 'top': 50, 'left': 10});
        final gradient = fromElement(element, object, {'opacity': ''});
        expect(gradient.coords['x1'], 0.3);
        expect(gradient.coords['y1'], 0.1);
        expect(gradient.coords['x2'], 0.2);
        expect(gradient.coords['y2'], 1);
      });
    });

    group('fromElement with x1,x2,y1,2 radial', () {
      final element = createSVGElement('radialGradient',
          {'fx': '30%', 'fy': '20%', 'cx': '0.1', 'cy': 1, 'r': '100%'});
      late FabricObject object;
      late Gradient gradient;

      setUpAll(() {
        object = FabricObject({'width': 200, 'height': 200});
        gradient = fromElement(element, object, {'opacity': ''});
      });

      test('should not change with width height', () {
        final coords = gradient.coords;
        expect(coords['x1'], 0.3);
        expect(coords['y1'], 0.2);
        expect(coords['x2'], 0.1);
        expect(coords['y2'], 1);
        expect(coords['r1'], 0);
        expect(coords['r2'], 1);
      });

      test('should not change with top left', () {
        object =
            FabricObject({'width': 200, 'height': 200, 'top': 10, 'left': 10});
        gradient = fromElement(element, object, {'opacity': ''});
        final coords = gradient.coords;
        expect(coords['x1'], 0.3);
        expect(coords['y1'], 0.2);
        expect(coords['x2'], 0.1);
        expect(coords['y2'], 1);
        expect(coords['r1'], 0);
        expect(coords['r2'], 1);
      });
    });

    group('fromElement with x1,x2,y1,2 radial userSpaceOnUse', () {
      final element = createSVGElement('radialGradient', {
        'fx': 30,
        'fy': 20,
        'cx': 15,
        'cy': 18,
        'r': 100,
        'gradientUnits': 'userSpaceOnUse',
      });

      test('should not change with width height', () {
        final object = FabricObject({'width': 200, 'height': 200});
        final gradient = fromElement(element, object, {'opacity': ''});
        final coords = gradient.coords;
        expect(coords['x1'], 30);
        expect(coords['y1'], 20);
        expect(coords['x2'], 15);
        expect(coords['y2'], 18);
        expect(coords['r1'], 0);
        expect(coords['r2'], 100);
      });

      test('should not change with top left', () {
        final object =
            FabricObject({'width': 200, 'height': 200, 'top': 50, 'left': 60});
        final gradient = fromElement(element, object, {'opacity': ''});
        final coords = gradient.coords;
        expect(coords['x1'], 30);
        expect(coords['y1'], 20);
        expect(coords['x2'], 15);
        expect(coords['y2'], 18);
        expect(coords['r1'], 0);
        expect(coords['r2'], 100);
      });
    });

    group('fromElement with x1,x2,y1,2 linear userSpaceOnUse', () {
      final element = createSVGElement('linearGradient', {
        'x1': 30,
        'y1': 20,
        'x2': 15,
        'y2': 18,
        'gradientUnits': 'userSpaceOnUse',
      });

      test('should not change with width height', () {
        final object = FabricObject({'width': 200, 'height': 200});
        final gradient = fromElement(element, object, {'opacity': ''});
        expect(gradient.coords['x1'], 30);
        expect(gradient.coords['y1'], 20);
        expect(gradient.coords['x2'], 15);
        expect(gradient.coords['y2'], 18);
      });

      test('should not change with top left', () {
        final object =
            FabricObject({'width': 200, 'height': 200, 'top': 40, 'left': 40});
        final gradient = fromElement(element, object, {'opacity': ''});
        expect(gradient.coords['x1'], 30);
        expect(gradient.coords['y1'], 20);
        expect(gradient.coords['x2'], 15);
        expect(gradient.coords['y2'], 18);
      });
    });

    test('fromElement radialGradient defaults', () {
      final element = createSVGElement('radialGradient');
      element.appendChild(
          createSVGElement('stop', {'offset': '0%', 'stop-color': 'white'}));
      element.appendChild(
          createSVGElement('stop', {'offset': '100%', 'stop-color': 'black'}));
      final object = FabricObject({'width': 100, 'height': 100});
      final gradient = fromElement(element, object, {});
      expect(gradient, isA<Gradient>());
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
      element.appendChild(
          createSVGElement('stop', {'offset': '100%', 'stop-color': 'black'}));
      final object = FabricObject({'width': 100, 'height': 100});
      final gradient = fromElement(element, object, {});
      expect(gradient.gradientTransform,
          [3.321, -0.6998, 0.4077, 1.9347, -440.9168, -408.0598]);
    });

    test('fromElement linearGradient colorStop attributes/styles', () {
      final element = _styledStops('linearGradient');
      final object = FabricObject({'width': 100, 'height': 100});
      final gradient = fromElement(element, object, {'opacity': ''});
      expect(gradient, isA<Gradient>());
      expect(gradient.coords['x1'], 0);
      expect(gradient.coords['y1'], 0);
      expect(gradient.coords['x2'], 1);
      expect(gradient.coords['y2'], 0);
      expect(gradient.colorStops[0].offset, 1);
      expect(gradient.colorStops[1].offset, 0.75);
      expect(gradient.colorStops[2].offset, 0.5);
      expect(gradient.colorStops[3].offset, 0);
      expect(gradient.colorStops[0].color, 'rgba(255,0,0,0.5)');
      expect(gradient.colorStops[1].color, 'rgba(0,0,255,0.9)');
      expect(gradient.colorStops[2].color, 'rgba(0,0,0,1)');
      expect(gradient.colorStops[3].color, 'rgba(0,0,0,1)');
    });

    test('fromElement radialGradient colorStop attributes/styles', () {
      final element = _styledStops('radialGradient');
      final object = FabricObject({'width': 100, 'height': 100});
      final gradient = fromElement(element, object, {'opacity': ''});
      expect(gradient, isA<Gradient>());
      expect(gradient.colorStops[0].offset, 1);
      expect(gradient.colorStops[1].offset, 0.75);
      expect(gradient.colorStops[2].offset, 0.5);
      expect(gradient.colorStops[3].offset, 0);
      expect(gradient.colorStops[0].color, 'rgba(255,0,0,0.5)');
      expect(gradient.colorStops[1].color, 'rgba(0,0,255,0.9)');
      expect(gradient.colorStops[2].color, 'rgba(0,0,0,1)');
      expect(gradient.colorStops[3].color, 'rgba(0,0,0,1)');
    });

    group('Attrivbute injection', () {
      test('id injection', () {
        final gradient = Gradient({'id': 'malicious"><script>'});
        final svg = gradient.toSVG(FabricObject({'width': 100, 'height': 100}));
        expect(svg, contains('id="SVGID_malicious&quot;&gt;&lt;script&gt;'));
      });

      test('stop color HTML injection', () {
        final gradient = Gradient({
          'colorStops': [
            {'offset': 0, 'color': 'red"><img src="x" onerror="alert(1)">'},
          ],
        });
        final svg = gradient.toSVG(FabricObject({'width': 100, 'height': 100}));
        expect(svg, isNot(contains('<img')));
        expect(svg, isNot(contains('onerror=')));
        expect(svg, isNot(contains('red"><img src="x" onerror="alert(1)">')));
        expect(svg, contains('style="stop-color:rgba(0,0,0,1);"'));
      });

      test('stop color CSS declaration injection', () {
        final gradient = Gradient({
          'colorStops': [
            {'offset': 0, 'color': 'red;stop-opacity:0'},
          ],
        });
        final svg = gradient.toSVG(FabricObject({'width': 100, 'height': 100}));
        expect(svg, isNot(contains('stop-opacity:0')));
        expect(svg, contains('style="stop-color:rgba(0,0,0,1);"'));
      });

      test('stop color rejects url-based payloads', () {
        final gradient = Gradient({
          'colorStops': [
            {'offset': 0, 'color': 'url(javascript:alert(1))'},
          ],
        });
        final svg = gradient.toSVG(FabricObject({'width': 100, 'height': 100}));
        expect(svg, isNot(contains('javascript:')));
        expect(svg, contains('style="stop-color:rgba(0,0,0,1);"'));
      });
    });
  });
}
