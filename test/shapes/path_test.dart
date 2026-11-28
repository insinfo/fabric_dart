// Port of fabric.js `src/shapes/Path.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:fabric_dart/src/shapes/path.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

import '../support/matchers.dart';
import '../support/utils.dart';

final Map<String, dynamic> REFERENCE_PATH_OBJECT =
    createReferenceObject('Path', {
  'left': 200,
  'top': 200,
  'width': 200,
  'height': 200,
  'fill': 'red',
  'stroke': 'blue',
  'strokeWidth': 0,
  'path': [
    ['M', 100, 100],
    ['L', 300, 100],
    ['L', 200, 300],
    ['Z'],
  ],
});

web.Element getPathElement(String path) => createSVGElement('path', {
      'd': path,
      'fill': 'red',
      'stroke': 'blue',
      'stroke-width': 1,
      'stroke-linecap': 'butt',
      'stroke-linejoin': 'miter',
      'stroke-miterlimit': 4,
    });

Path makePathObject() => Path('M 100 100 L 300 100 L 200 300 z', {
      'fill': 'red',
      'stroke': 'blue',
      'strokeLineCap': 'butt',
      'strokeLineJoin': 'miter',
      'strokeMiterLimit': 4,
      'strokeWidth': 0,
    });

void updatePath(Path pathObject, Object value, bool preservePosition) {
  final left = pathObject.left, top = pathObject.top;
  pathObject.$setPath(value);
  if (preservePosition) {
    pathObject.set({'left': left, 'top': top});
  }
}

Map<String, dynamic> omit(Map<String, dynamic> map, List<String> keys) =>
    Map<String, dynamic>.of(map)..removeWhere((k, _) => keys.contains(k));

void main() {
  group('Path', () {
    test('constructor', () {
      expect(Path.new, isNotNull, reason: 'Path class should exist');
      final path = makePathObject();
      expect(path, isA<Path>());
      expect(path, isA<FabricObject>());
      expect(path.constructorType, 'Path');
      expect(() => Path(null), returnsNormally,
          reason: 'should not throw error on empty path');
    });

    test('initialize', () {
      final path =
          Path('M 100 100 L 200 100 L 170 200 z', {'top': 0, 'strokeWidth': 0});
      expect(path.left, 150);
      expect(path.top, 0);
    });

    test('initialize with strokeWidth', () {
      final path = Path('M 100 100 L 200 100 L 170 200 z', {'strokeWidth': 50});
      expect(path.left, 150);
      expect(path.top, 150);
    });

    test('initialize with strokeWidth with originX and originY center/center',
        () {
      final path = Path('M 100 100 L 200 100 L 170 200 z',
          {'strokeWidth': 4, 'originX': 'center', 'originY': 'center'});
      expect(path.left, 150);
      expect(path.top, 150);
    });

    test('initialize with strokeWidth with originX and originY top/left', () {
      final path = Path('M 100 100 L 200 100 L 170 200 z',
          {'strokeWidth': 4, 'originX': 'left', 'originY': 'top'});
      expect(path.left, 98);
      expect(path.top, 98);
    });

    test('initialize with strokeWidth with originX and originY bottom/right',
        () {
      final path = Path('M 100 100 L 200 100 L 170 200 z',
          {'strokeWidth': 4, 'originX': 'right', 'originY': 'bottom'});
      expect(path.left, 202);
      expect(path.top, 202);
    });

    test('set path after initialization', () {
      final path =
          Path('M 100 100 L 200 100 L 170 200 z', REFERENCE_PATH_OBJECT);
      updatePath(path, REFERENCE_PATH_OBJECT['path'] as List, true);
      expect(path.toObject(), equals(REFERENCE_PATH_OBJECT));

      updatePath(path, REFERENCE_PATH_OBJECT['path'] as List, false);
      path.set(omit(REFERENCE_PATH_OBJECT, ['path']));
      updatePath(path, 'M 100 100 L 300 100 L 200 300 z', true);

      expect(path.toObject(), equals(makePathObject().toObject()));
    });

    test(
        'Path initialized with strokeWidth takes that in account for positioning',
        () {
      final path =
          Path('M 100 100 L 200 100 L 170 200 z', REFERENCE_PATH_OBJECT);
      updatePath(path, REFERENCE_PATH_OBJECT['path'] as List, true);
      expect(path.toObject(), equals(REFERENCE_PATH_OBJECT));

      updatePath(path, REFERENCE_PATH_OBJECT['path'] as List, false);
      path.set(omit(REFERENCE_PATH_OBJECT, ['path']));
      updatePath(path, 'M 100 100 L 300 100 L 200 300 z', true);

      expect(path.toObject(), equals(makePathObject().toObject()));
    });

    test('toString', () {
      expect(makePathObject().toString, isA<Function>());
      expect(makePathObject().toString(),
          '#<Path (4): { "top": 200, "left": 200 }>');
    });

    test('toObject', () {
      expect(makePathObject().toObject, isA<Function>());
      expect(makePathObject().toObject(), equals(REFERENCE_PATH_OBJECT));
    });

    test('toObject with defaults', () {
      final path = makePathObject();
      path.top = (Path.getDefaults()['top'] as num).toDouble();
      path.left = (Path.getDefaults()['left'] as num).toDouble();
      path.includeDefaultValues = false;
      final obj = path.toObject();
      expect(obj['top'], Path.getDefaults()['top']);
      expect(obj['left'], Path.getDefaults()['left']);
    });

    test('toSVG', () {
      expect(makePathObject().toSVG, isA<Function>());
      expect(
        makePathObject().toSVG(),
        equalsSVG(
            '<g transform="matrix(1 0 0 1 200 200)"  >\n<path style="stroke: rgb(0,0,255); stroke-width: 0; stroke-dasharray: none; stroke-linecap: butt; stroke-dashoffset: 0; stroke-linejoin: miter; stroke-miterlimit: 4; fill: rgb(255,0,0); fill-rule: nonzero; opacity: 1;"  transform=" translate(-200, -200)" d="M 100 100 L 300 100 L 200 300 Z" stroke-linecap="round" />\n</g>\n'),
      );
    });

    test('toSVG of path with a strokeWidth', () {
      final path = makePathObject();
      path.strokeWidth = 2;
      expect(
        path.toSVG(),
        equalsSVG(
            '<g transform="matrix(1 0 0 1 200 200)"  >\n<path style="stroke: rgb(0,0,255); stroke-width: 2; stroke-dasharray: none; stroke-linecap: butt; stroke-dashoffset: 0; stroke-linejoin: miter; stroke-miterlimit: 4; fill: rgb(255,0,0); fill-rule: nonzero; opacity: 1;"  transform=" translate(-200, -200)" d="M 100 100 L 300 100 L 200 300 Z" stroke-linecap="round" />\n</g>\n'),
      );
    });

    test('toSVG with a clipPath path', () {
      final path = makePathObject();
      path.clipPath = makePathObject();
      expect(
        path.toSVG(),
        equalsSVG(
            '<g transform="matrix(1 0 0 1 200 200)" clip-path="url(#CLIPPATH_0)"  >\n<clipPath id="CLIPPATH_0" >\n\t<path transform="matrix(1 0 0 1 200 200) translate(-200, -200)" d="M 100 100 L 300 100 L 200 300 Z" stroke-linecap="round" />\n</clipPath>\n<path style="stroke: rgb(0,0,255); stroke-width: 0; stroke-dasharray: none; stroke-linecap: butt; stroke-dashoffset: 0; stroke-linejoin: miter; stroke-miterlimit: 4; fill: rgb(255,0,0); fill-rule: nonzero; opacity: 1;"  transform=" translate(-200, -200)" d="M 100 100 L 300 100 L 200 300 Z" stroke-linecap="round" />\n</g>\n'),
      );
    });

    test('toSVG with a clipPath path absolutePositioned', () {
      final path = makePathObject();
      path.clipPath = makePathObject();
      path.clipPath!.absolutePositioned = true;
      expect(
        path.toSVG(),
        equalsSVG(
            '<g clip-path="url(#CLIPPATH_0)"  >\n<g transform="matrix(1 0 0 1 200 200)"  >\n<clipPath id="CLIPPATH_0" >\n\t<path transform="matrix(1 0 0 1 200 200) translate(-200, -200)" d="M 100 100 L 300 100 L 200 300 Z" stroke-linecap="round" />\n</clipPath>\n<path style="stroke: rgb(0,0,255); stroke-width: 0; stroke-dasharray: none; stroke-linecap: butt; stroke-dashoffset: 0; stroke-linejoin: miter; stroke-miterlimit: 4; fill: rgb(255,0,0); fill-rule: nonzero; opacity: 1;"  transform=" translate(-200, -200)" d="M 100 100 L 300 100 L 200 300 Z" stroke-linecap="round" />\n</g>\n</g>\n'),
      );
    });

    test('path array not shared when cloned', () async {
      final originalPath = makePathObject();
      final clonedPath = await originalPath.clone() as Path;
      clonedPath.path[0][1] = 200.0;
      expect(originalPath.path[0][1], 100);
    });

    test('toDatalessObject', () {
      expect(makePathObject().toDatalessObject, isA<Function>());
      expect(
          makePathObject().toDatalessObject(), equals(REFERENCE_PATH_OBJECT));
    });

    test('toDatalessObject with sourcePath', () {
      final path = makePathObject();
      const src = 'http://example.com/';
      path.sourcePath = src;
      expect(
        path.toDatalessObject(),
        equals({
          ...omit(REFERENCE_PATH_OBJECT, ['path']),
          'sourcePath': src
        }),
      );
    });

    test('complexity', () {
      expect(makePathObject().complexity, isA<Function>());
    });

    test('fromObject', () async {
      expect(Path.fromObject, isA<Function>());
      final path = await Path.fromObject(REFERENCE_PATH_OBJECT);
      expect(path, isA<Path>());
      expect(path.toObject(), equals(REFERENCE_PATH_OBJECT));
    });

    test('fromObject with sourcePath', () async {
      expect(Path.fromObject, isA<Function>());
      final path = await Path.fromObject(REFERENCE_PATH_OBJECT);
      expect(path, isA<Path>());
      expect(path.toObject(), equals(REFERENCE_PATH_OBJECT));
    });

    test('fromElement', () async {
      expect(Path.fromElement, isA<Function>());
      final elPath = createSVGElement('path', {
        'd': 'M 100 100 L 300 100 L 200 300 z',
        'fill': 'red',
        'opacity': 1,
        'stroke': 'blue',
        'stroke-width': 0,
        'stroke-dasharray': '5, 2',
        'stroke-linecap': 'round',
        'stroke-linejoin': 'bevel',
        'stroke-miterlimit': 5,
        'transform': 'scale(2)',
      });
      final path = await Path.fromElement(elPath);
      expect(path, isA<Path>());
      expect(
        path.toObject(),
        equals({
          ...REFERENCE_PATH_OBJECT,
          'strokeDashArray': [5, 2],
          'strokeLineCap': 'round',
          'strokeLineJoin': 'bevel',
          'strokeMiterLimit': 5,
        }),
      );

      elPath.setAttribute('transform', 'rotate(90)');
      final rotatedPath = await Path.fromElement(elPath);
      expect(rotatedPath.get('transformMatrix'), equals([0, 1, -1, 0, 0, 0]));
    });

    test('numbers with leading decimal point', () async {
      expect(Path.fromElement, isA<Function>());
      final elPath = createSVGElement('path', {
        'd': 'M 100 100 L 300 100 L 200 300 z',
        'transform': 'scale(.2)',
      });
      final path = await Path.fromElement(elPath);
      expect(path, isA<Path>());
      expect(path.get('transformMatrix'), equals([0.2, 0, 0, 0.2, 0, 0]));
    });

    test('multiple sequences in path commands', () async {
      final obj = await Path.fromElement(
          getPathElement('M100 100 l 200 200 300 300 400 -50 z'));
      expect(obj.path[0], equals(['M', 100, 100]));
      expect(obj.path[1], equals(['L', 300, 300]));
      expect(obj.path[2], equals(['L', 600, 600]));
      expect(obj.path[3], equals(['L', 1000, 550]));

      final obj2 = await Path.fromElement(getPathElement(
          'c 0,-53.25604 43.17254,-96.42858 96.42857,-96.42857 53.25603,0 96.42857,43.17254 96.42857,96.42857'));
      expect(
          obj2.path[0],
          equals(
              ['C', 0, -53.25604, 43.17254, -96.42858, 96.42857, -96.42857]));
      expect(
          obj2.path[1],
          equals([
            'C',
            149.6846,
            -96.42857,
            192.85714,
            -53.256029999999996,
            192.85714,
            0
          ]));
    });

    test('multiple M/m coordinates converted all L', () async {
      final obj = await Path.fromElement(
          getPathElement('M100 100 200 200 150 50 m 300 300 400 -50 50 100'));
      expect(obj.path[0], equals(['M', 100, 100]));
      expect(obj.path[1], equals(['L', 200, 200]));
      expect(obj.path[2], equals(['L', 150, 50]));
      expect(obj.path[3], equals(['M', 450, 350]));
      expect(obj.path[4], equals(['L', 850, 300]));
      expect(obj.path[5], equals(['L', 900, 400]));
    });

    test('multiple M/m commands converted all as M commands', () async {
      final obj = await Path.fromElement(getPathElement(
          'M100 100 M 200 200 M150 50 m 300 300 m 400 -50 m 50 100'));
      expect(obj.path[0], equals(['M', 100, 100]));
      expect(obj.path[1], equals(['M', 200, 200]));
      expect(obj.path[2], equals(['M', 150, 50]));
      expect(obj.path[3], equals(['M', 450, 350]));
      expect(obj.path[4], equals(['M', 850, 300]));
      expect(obj.path[5], equals(['M', 900, 400]));
    });

    test('compressed path commands', () async {
      final obj = await Path.fromElement(getPathElement(
          'M56.224 84.12C-.047.132-.138.221-.322.215.046-.131.137-.221.322-.215z'));
      expect(obj.path[0], equals(['M', 56.224, 84.12]));
      expect(obj.path[1],
          equals(['C', -0.047, 0.132, -0.138, 0.221, -0.322, 0.215]));
      expect(obj.path[2],
          equals(['C', 0.046, -0.131, 0.137, -0.221, 0.322, -0.215]));
      expect(obj.path[3], equals(['Z']));
    });

    test('compressed path commands with e^x', () async {
      final obj = await Path.fromElement(getPathElement(
          'M56.224e2 84.12E-2C-.047.132-.138.221-.322.215.046-.131.137-.221.322-.215m-.050 -20.100z'));
      expect(obj.path[0], equals(['M', 5622.4, 0.8412]));
      expect(obj.path[1],
          equals(['C', -0.047, 0.132, -0.138, 0.221, -0.322, 0.215]));
      expect(obj.path[2],
          equals(['C', 0.046, -0.131, 0.137, -0.221, 0.322, -0.215]));
      expect(obj.path[3], equals(['M', 0.272, -20.315]));
      expect(obj.path[4], equals(['Z']));
    });

    test('can parse arcs with rx and ry set to 0', () {
      final path = Path(
          'M62.87543,168.19448H78.75166a0,0,0,0,1,0,0v1.9884a6.394,6.394,0,0,1-6.394,6.394H69.26939a6.394,6.394,0,0,1-6.394-6.394v-1.9884A0,0,0,0,1,62.87543,168.19448Z');
      // the first zero radius arc ends where it starts and is dropped, the last
      // one moves by 4e-5 and becomes a line
      expect(path.path.length, 10);
    });
  });
}
