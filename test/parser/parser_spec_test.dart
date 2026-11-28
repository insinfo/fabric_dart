// Port of fabric.js `src/parser/parser.spec.ts`.
@TestOn('browser')
library;

import 'dart:math' as math;

import 'package:fabric_dart/src/class_registry.dart';
import 'package:fabric_dart/src/gradient/gradient.dart';
import 'package:fabric_dart/src/parser/get_css_rules.dart';
import 'package:fabric_dart/src/parser/js_compat.dart';
import 'package:fabric_dart/src/parser/load_svg_from_string.dart';
import 'package:fabric_dart/src/parser/parse_attributes.dart';
import 'package:fabric_dart/src/parser/parse_font_declaration.dart';
import 'package:fabric_dart/src/parser/parse_points_attribute.dart';
import 'package:fabric_dart/src/parser/parse_style_attribute.dart';
import 'package:fabric_dart/src/parser/parse_transform_attribute.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:fabric_dart/src/shapes/path.dart';
import 'package:fabric_dart/src/shapes/rect.dart';
import 'package:fabric_dart/src/util/misc/cos.dart';
import 'package:fabric_dart/src/util/misc/sin.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

/// Local copy of `test/utils.ts#createSVGElement`.
web.Element createSVGElement(String tag,
    [Map<String, Object> attrs = const {}]) {
  final el = web.document.createElementNS('http://www.w3.org/2000/svg', tag);
  attrs.forEach((key, value) => el.setAttribute(key, '$value'));
  return el;
}

web.Element makeElement() => createSVGElement('path', {
      'cx': 101,
      'x': 102,
      'cy': 103,
      'y': 104,
      'r': 105,
      'opacity': 0.45,
      'fill-rule': 'foo',
      'stroke-width': 4,
    });

String _randomOpacity() =>
    (math.Random().nextDouble()).toStringAsFixed(2); // NOSONAR: test opacity.

void main() {
  group('fabric.Parser', () {
    test('parseAttributes', () {
      final attributeNames =
          'cx cy x y r opacity fill-rule stroke-width transform fill fill-rule'
              .split(' ');
      expect(parseAttributes(makeElement(), attributeNames), {
        'left': 102,
        'top': 104,
        'radius': 105,
        'opacity': 0.45,
        'fillRule': 'foo',
        'strokeWidth': 4,
      });
    });

    test('parseAttributesNoneValues', () {
      final element =
          createSVGElement('path', {'fill': 'none', 'stroke': 'none'});
      expect(parseAttributes(element, 'fill stroke'.split(' ')),
          {'fill': '', 'stroke': ''});
    });

    test('parseAttributesFillRule', () {
      final element = createSVGElement('path', {'fill-rule': 'evenodd'});
      expect(parseAttributes(element, ['fill-rule']), {'fillRule': 'evenodd'});
    });

    test('parseAttributesFillRuleWithoutTransformation', () {
      final element = createSVGElement('path', {'fill-rule': 'inherit'});
      expect(parseAttributes(element, ['fill-rule']), {'fillRule': 'inherit'});
    });

    test('parseAttributesTransform', () {
      final element =
          createSVGElement('path', {'transform': 'translate(5, 10)'});
      expect(parseAttributes(element, ['transform']), {
        'transformMatrix': [1, 0, 0, 1, 5, 10],
      });
    });

    test('parseAttributesWithParent', () {
      final element = createSVGElement('path', {'x': '100'});
      final parent = createSVGElement('g', {'y': '200'});
      final grandParent = createSVGElement('g', {'fill': 'red'});
      parent.appendChild(element);
      grandParent.appendChild(parent);
      expect(parseAttributes(element, 'x y fill'.split(' ')),
          {'fill': 'red', 'left': 100, 'top': 200});
    });

    test('parseAttributesWithGrandParentSvg', () {
      final element = createSVGElement('path', {'x': '100'});
      final parent = createSVGElement('g', {'y': '200'});
      final grandParent =
          createSVGElement('svg', {'width': '600', 'height': '600'});
      parent.appendChild(element);
      grandParent.appendChild(parent);
      expect(parseAttributes(element, 'x y width height'.split(' ')),
          {'left': 100, 'top': 200, 'width': 600, 'height': 600});
    });

    test('parseAttributeFontValueStartWithFontSize', () {
      final element =
          createSVGElement('path', {'style': 'font: 15px arial, sans-serif;'});
      expect(parseAttributes(element, ['font']), {
        'font': '15px arial, sans-serif',
        'fontSize': 15,
        'fontFamily': 'arial, sans-serif',
      });
    });

    test('parseStyleAttribute', () {
      final element = createSVGElement('path', {
        'style': 'left:10px;top:22.3em;width:103.45pt;height:20%;',
      });
      expect(parseStyleAttribute(element), {
        'left': '10px',
        'top': '22.3em',
        'width': '103.45pt',
        'height': '20%',
      });
    });

    test('parseStyleAttribute with one pair', () {
      final element = createSVGElement('path', {'style': 'left:10px'});
      expect(parseStyleAttribute(element), {'left': '10px'});
    });

    test('parseStyleAttribute with trailing spaces', () {
      final element =
          createSVGElement('path', {'style': 'left:10px;  top:5px;  '});
      expect(parseStyleAttribute(element), {'left': '10px', 'top': '5px'});
    });

    test('parseStyleAttribute with empty declarations', () {
      final element =
          createSVGElement('path', {'style': 'left:10px; ; top:5px; ;'});
      expect(parseStyleAttribute(element), {'left': '10px', 'top': '5px'});
    });

    test('parseStyleAttribute with a blank style', () {
      final element = createSVGElement('path', {'style': ' '});
      expect(parseStyleAttribute(element), <String, dynamic>{});
    });

    test('parseStyleAttribute with value normalization', () {
      final element = createSVGElement(
          'path', {'style': 'fill:none;  stroke-dasharray: 2 0.4;'});
      expect(parseStyleAttribute(element),
          {'fill': 'none', 'stroke-dasharray': '2 0.4'});
    });

    test('parseStyleAttribute with short font declaration', () {
      final element = createSVGElement(
          'path', {'style': 'font: italic 12px Arial,Helvetica,sans-serif'});
      final styleObj = parseStyleAttribute(element);
      if (jsTruthy(styleObj['font'])) {
        parseFontDeclaration(styleObj['font'] as String, styleObj);
      }
      expect(styleObj, {
        'font': 'italic 12px Arial,Helvetica,sans-serif',
        'fontSize': 12,
        'fontStyle': 'italic',
        'fontFamily': 'Arial,Helvetica,sans-serif',
      });

      element.setAttribute(
          'style', 'font: italic 1.5em Arial,Helvetica,sans-serif');
      final styleObj2 = parseStyleAttribute(element);
      if (jsTruthy(styleObj2['font'])) {
        parseFontDeclaration(styleObj2['font'] as String, styleObj2);
      }
      expect(styleObj2, {
        'font': 'italic 1.5em Arial,Helvetica,sans-serif',
        'fontSize': 24,
        'fontStyle': 'italic',
        'fontFamily': 'Arial,Helvetica,sans-serif',
      });
    });

    test('parseAttributes (style to have higher priority than attribute)', () {
      final element =
          createSVGElement('path', {'style': 'fill:red', 'fill': 'green'});
      expect(parseAttributes(element, Path.ATTRIBUTE_NAMES), {'fill': 'red'});
    });

    test('parseAttributes stroke-opacity and fill-opacity', () {
      final element = createSVGElement('path', {
        'style': 'fill:rgb(100,200,50);fill-opacity:0.2;',
        'stroke': 'green',
        'stroke-opacity': '0.5',
        'fill': 'green',
      });
      expect(parseAttributes(element, Path.ATTRIBUTE_NAMES), {
        'fill': 'rgba(100,200,50,0.2)',
        'stroke': 'rgba(0,128,0,0.5)',
        'fillOpacity': 0.2,
        'strokeOpacity': 0.5,
      });
    });

    test('parse 0 attribute', () {
      final element = createSVGElement('path', {'opacity': 0});
      expect(parseAttributes(element, Path.ATTRIBUTE_NAMES), {'opacity': 0});
    });

    test('parsePointsAttribute', () {
      final element = createSVGElement('polygon', {
        'points':
            '10,  12           20 ,22,  -0.52,0.001 2.3e2,2.3E-2, 10,-1     ',
      });
      final p = parsePointsAttribute(element.getAttribute('points'));
      expect([p[0].x, p[0].y], [10, 12]);
      expect([p[1].x, p[1].y], [20, 22]);
      expect([p[2].x, p[2].y], [-0.52, 0.001]);
      expect([p[3].x, p[3].y], [2.3e2, 2.3e-2]);
      expect([p[4].x, p[4].y], [10, -1]);
    });

    test('parseTransformAttribute', () {
      expect(parseTransformAttribute('translate(5,10)'), [1, 0, 0, 1, 5, 10]);
      expect(parseTransformAttribute('translate(-10,-20)'),
          [1, 0, 0, 1, -10, -20]);
      const ANGLE_DEG = 90;
      const ANGLE = (ANGLE_DEG * math.pi) / 180;
      expect(parseTransformAttribute('rotate($ANGLE_DEG)'),
          [cos(ANGLE), sin(ANGLE), -sin(ANGLE), cos(ANGLE), 0, 0]);
      expect(parseTransformAttribute('scale(3.5)'), [3.5, 0, 0, 3.5, 0, 0]);
      expect(parseTransformAttribute('scale(2 13)'), [2, 0, 0, 13, 0, 0]);
      expect(parseTransformAttribute('skewX(2)'),
          [1, 0, 0.03492076949174773, 1, 0, 0]);
      expect(parseTransformAttribute('skewY(234.111)'),
          [1, 1.3820043381762832, 0, 1, 0, 0]);
      expect(parseTransformAttribute('matrix(1,2,3.3,-4,5E1,6e-1)'),
          [1, 2, 3.3, -4, 50, 0.6]);
      expect(parseTransformAttribute('translate(21,31) translate(11,22)'),
          [1, 0, 0, 1, 32, 53]);
      expect(
          parseTransformAttribute('scale(2 13) translate(5,15) skewX(11.22)'),
          [2, 0, 0.3967362169237356, 13, 10, 195]);
    });

    test('parseNestedTransformAttribute', () {
      final element =
          createSVGElement('path', {'transform': 'translate(10 10)'});
      final parent = createSVGElement('g', {'transform': 'translate(50)'});
      parent.appendChild(element);
      expect(parseAttributes(element, ['transform'])['transformMatrix'],
          [1, 0, 0, 1, 60, 10]);
    });

    const useRect =
        '<defs><rect id="myrect" width="300" height="100" style="fill:rgb(0,0,255);stroke-width:1;stroke:rgb(0,0,0)"/></defs>';

    test('parseSVGFromString id polyfill', () async {
      final loaded = await loadSVGFromString(
          '<?xml version="1.0" standalone="no"?><svg width="100%" height="100%" version="1.1" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink">'
          '$useRect<use xlink:href="#myrect" x="50" y="50" ></use></svg>');
      expect(loaded.objects[0]!.constructorType, 'Rect');
    });

    test('parseSVGFromString with gradient and fill url with quotes', () async {
      const d =
          'M 851 128 A 87 87 0 0 1 764 215 A 87 87 0 0 1 677 128 A 87 87 0 0 1 764 41 A 87 87 0 0 1 851 128 Z';
      final loaded = await loadSVGFromString(
          '<?xml version="1.0" encoding="utf-8"?>'
          '<svg viewBox="0 0 1400 980" xmlns="http://www.w3.org/2000/svg" width="1400px" height="980px" version="1.1" >'
          '<linearGradient id="SVGID_11_" gradientUnits="userSpaceOnUse" x1="702.4817" y1="66.4817" x2="825.5183" y2="189.5183">'
          '<stop offset="0" style="stop-color:#FBB03B"/>'
          '<stop offset="0.2209" style="stop-color:#FBAC3A"/>'
          '<stop offset="0.4348" style="stop-color:#F9A037"/>'
          '<stop offset="0.6458" style="stop-color:#F78D32"/>'
          '<stop offset="0.8538" style="stop-color:#F4722A"/>'
          '<stop offset="1" style="stop-color:#F15A24"/>'
          '</linearGradient>'
          '<path d="$d" class="st13" style="fill: url(\'#SVGID_11_\');"/>'
          '<path d="$d" class="st13" style="fill: url(#SVGID_11_);"/>'
          '<path d="$d" class="st13" style=\'fill: url("#SVGID_11_");\'/>'
          '</svg>');
      for (var i = 0; i < 3; i++) {
        expect((loaded.objects[i]!.fill as Gradient).type, 'linear');
      }
    });

    test('parseSVGFromString with gradients referenced by plain href',
        () async {
      final loaded = await loadSVGFromString(
          '<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink">'
          '<linearGradient id="units" gradientUnits="userSpaceOnUse"/>'
          '<linearGradient id="href" x1="0" y1="0" x2="100" y2="0" href="#units">'
          '<stop offset="0" stop-color="black"/><stop offset="1" stop-color="white"/>'
          '</linearGradient>'
          '<linearGradient id="base" gradientUnits="userSpaceOnUse" x1="0" y1="0" x2="100" y2="0">'
          '<stop offset="0" stop-color="blue"/><stop offset="1" stop-color="yellow"/>'
          '</linearGradient>'
          '<linearGradient id="xlink" xlink:href="#base"/>'
          '<linearGradient id="chain" href="#xlink"/>'
          '<rect width="100" height="50" fill="url(#href)"/>'
          '<rect width="100" height="50" fill="url(#chain)"/>'
          '</svg>');
      final inherited = loaded.objects[0]!.fill as Gradient;
      final chained = loaded.objects[1]!.fill as Gradient;
      expect(inherited.gradientUnits, 'pixels');
      expect(inherited.colorStops, hasLength(2));
      expect(chained.gradientUnits, 'pixels');
      expect(chained.colorStops, hasLength(2));
    });

    test('parseSVGFromString with href', () async {
      final loaded = await loadSVGFromString(
          '<?xml version="1.0" standalone="no"?><svg width="100%" height="100%" version="1.1" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink">'
          '$useRect<use href="#myrect" x="50" y="50" ></use></svg>');
      expect(loaded.objects[0]!.constructorType, 'Rect');
    });

    test('parseSVGFromString nested opacity', () async {
      final loaded = await loadSVGFromString(
          '<?xml version="1.0" encoding="UTF-8"?>'
          '<svg version="1.2" baseProfile="tiny" xml:id="svg-root" width="300" height="400" '
          'viewBox="0 0 300 400" xmlns="http://www.w3.org/2000/svg" '
          'xmlns:xlink="http://www.w3.org/1999/xlink" xmlns:xe="http://www.w3.org/2001/xml-events">'
          '<defs><style>.cls-3{opacity:0.5;}.cls-4{opacity:0.5;}</style></defs>'
          '<g fill="red" stroke="#000000" fill-opacity="0.5">'
          '<circle cx="50" cy="50" r="50" fill-opacity="1" fill="rgba(255,0,0,0.3)" />'
          '<circle cx="150" cy="50" r="50" fill="rgba(0,255,0,0.5)" />'
          '<circle cx="50" cy="150" r="50" />'
          '<circle cx="150" cy="150" r="50" fill-opacity="0.5" fill="rgb(0,0,255)" />'
          '<circle cx="250" cy="50" r="50" fill-opacity="0.5" fill="rgba(0,0,255,0.5)" />'
          '<circle cx="250" cy="150" r="50" fill-opacity="1" fill="rgb(0,0,255)" />'
          '</g>'
          '<g class="cls-3" transform="translate(0,200)">'
          '<circle cx="50" cy="50" r="50" class="cls-4" fill="red" />'
          '<circle cx="150" cy="50" r="50" fill="red" />'
          '</g>'
          '</svg>');
      final o = loaded.objects;
      expect(o[0]!.fill, 'rgba(255,0,0,0.3)');
      expect(o[0]!.get('fillOpacity'), 1);
      expect(o[1]!.fill, 'rgba(0,255,0,0.25)');
      expect(o[1]!.get('fillOpacity'), 0.5);
      expect(o[2]!.fill, 'rgba(255,0,0,0.5)');
      expect(o[2]!.get('fillOpacity'), 0.5);
      expect(o[3]!.fill, 'rgba(0,0,255,0.5)');
      expect(o[3]!.get('fillOpacity'), 0.5);
      expect(o[4]!.fill, 'rgba(0,0,255,0.25)');
      expect(o[4]!.get('fillOpacity'), 0.5);
      expect(o[5]!.fill, 'rgba(0,0,255,1)');
      expect(o[5]!.get('fillOpacity'), 1);
      expect(o[6]!.opacity, 0.25);
      expect(o[7]!.opacity, 0.5);
    });

    test('parseSVGFromString path fill-opacity with gradient', () async {
      final loaded = await loadSVGFromString(
          '<?xml version="1.0" encoding="UTF-8"?>'
          '<svg version="1.2" baseProfile="tiny" xml:id="svg-root" width="300" height="400" '
          'viewBox="0 0 300 400" xmlns="http://www.w3.org/2000/svg" '
          'xmlns:xlink="http://www.w3.org/1999/xlink" xmlns:xe="http://www.w3.org/2001/xml-events">'
          '<linearGradient id="red-to-red">'
          '<stop offset="0%" stop-color="#00ff00" stop-opacity="0.5"/>'
          '<stop offset="100%" stop-color="#ff0000"/>'
          '</linearGradient>'
          '<path d="M 0 0 l 100 0 l 0 100 l -100 0 z" fill="url(#red-to-red)" fill-opacity="0.5"/>'
          '</svg>');
      final fill = loaded.objects[0]!.fill as Gradient;
      expect(fill.colorStops[0].color, 'rgba(255,0,0,0.5)');
      expect(fill.colorStops[1].color, 'rgba(0,255,0,0.25)');
    });

    test('parseSVGFromString with svg:namespace', () async {
      final loaded = await loadSVGFromString(
          '<?xml version="1.0" standalone="no"?><svg width="100%" height="100%" version="1.1" xmlns:svg="http://www.w3.org/2000/svg" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink">'
          '<svg:defs><svg:rect id="myrect" width="300" height="100" style="fill:rgb(0,0,255);stroke-width:1;stroke:rgb(0,0,0)"/></svg:defs>'
          '<svg:use xlink:href="#myrect" x="50" y="50" ></svg:use>'
          '</svg>');
      expect(loaded.objects[0]!.constructorType, 'Rect');
    });

    test('opacity attribute', () async {
      const tagNames = [
        'Rect',
        'Path',
        'Circle',
        'Ellipse',
        'Polygon',
        'Polyline',
        'Text',
      ];
      for (final tagName in tagNames) {
        final opacityValue = _randomOpacity();
        final el =
            createSVGElement(tagName.toLowerCase(), {'opacity': opacityValue});
        final obj = await classRegistry
            .getSVGClass(tagName.toLowerCase())!
            .fromElement!(el, {}) as FabricObject;
        expect(obj.opacity, parseFloat(opacityValue), reason: tagName);
      }
    });

    test('fill-opacity attribute with fill attribute', () async {
      final opacityValue = _randomOpacity();
      final el = createSVGElement(
          'rect', {'fill-opacity': opacityValue, 'fill': '#FF0000'});
      final obj = await Rect.fromElement(el);
      expect(
          obj.fill, 'rgba(255,0,0,${jsNumToString(parseFloat(opacityValue))})');
    });

    test('fill-opacity attribute without fill attribute', () async {
      final opacityValue = _randomOpacity();
      final el = createSVGElement('rect', {'fill-opacity': opacityValue});
      final obj = await Rect.fromElement(el);
      expect(
          obj.fill, 'rgba(0,0,0,${jsNumToString(parseFloat(opacityValue))})');
    });

    test('fill-opacity attribute with fill none', () async {
      final el = createSVGElement(
          'rect', {'fill-opacity': _randomOpacity(), 'fill': 'none'});
      final obj = await Rect.fromElement(el);
      expect(obj.fill, '');
    });

    test('stroke-opacity attribute with stroke attribute', () async {
      final opacityValue = _randomOpacity();
      final el = createSVGElement(
          'rect', {'stroke-opacity': opacityValue, 'stroke': '#FF0000'});
      final obj = await Rect.fromElement(el);
      expect(obj.stroke,
          'rgba(255,0,0,${jsNumToString(parseFloat(opacityValue))})');
    });

    test('stroke-opacity attribute without stroke attribute', () async {
      final el = createSVGElement('rect', {'stroke-opacity': _randomOpacity()});
      final obj = await Rect.fromElement(el);
      expect(obj.stroke, isNull);
    });

    test('stroke-opacity attribute with stroke none', () async {
      final el = createSVGElement(
          'rect', {'stroke-opacity': _randomOpacity(), 'stroke': 'none'});
      final obj = await Rect.fromElement(el);
      expect(obj.stroke, '');
    });

    test('getCssRule', () {
      final doc = web.document.implementation.createHTMLDocument('');
      final styleElement = doc.createElement('style');
      styleElement.textContent =
          'g polygon.cls, rect {fill:#FF0000; stroke:#000000;stroke-width:0.25px;}    polygon.cls {fill:none;stroke:#0000FF;}';
      doc.body!.appendChild(styleElement);
      expect(getCSSRules(doc), {
        'g polygon.cls': {
          'fill': '#FF0000',
          'stroke': '#000000',
          'stroke-width': '0.25px',
        },
        'rect': {
          'fill': '#FF0000',
          'stroke': '#000000',
          'stroke-width': '0.25px',
        },
        'polygon.cls': {'fill': 'none', 'stroke': '#0000FF'},
      });

      final elPolygon = createSVGElement('polygon', {
        'points': '10,12 20,22',
        'class': 'cls',
        'svgUid': 'uniqueId',
      });
      expect(
          parseAttributes(elPolygon, ['fill', 'stroke']), <String, dynamic>{});

      styleElement.textContent = '\t\n';
      expect(getCSSRules(doc), <String, dynamic>{});
    });

    test('getCssRule with same selectors', () {
      final doc = web.document.implementation.createHTMLDocument('');
      final styleElement = doc.createElement('style');
      styleElement.textContent =
          '.cls1,.cls2 { fill: #FF0000;} .cls1 { stroke: #00FF00;} .cls3,.cls1 { stroke-width: 3;}';
      doc.body!.appendChild(styleElement);
      expect(getCSSRules(doc), {
        '.cls1': {'fill': '#FF0000', 'stroke': '#00FF00', 'stroke-width': '3'},
        '.cls2': {'fill': '#FF0000'},
        '.cls3': {'stroke-width': '3'},
      });
    });

    test('parseSVGFromString with nested clippath', () async {
      final loaded = await loadSVGFromString(
          '<svg viewBox="0 0 128 128" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink">'
          '<clipPath id="b">'
          '<rect id="c" transform="matrix(-1 -4.4884e-11 4.4884e-11 -1 128 55.312)" x="44" y="4" width="40" height="47.31"/>'
          '</clipPath>'
          '<g clip-path="url(#b)">'
          '<clipPath id="i">'
          '<polygon id="j" points="50.87 3.55 45.67 12.48 44.86 23.39 47.16 24.88 48.47 21.35 69.12 11.86 78.16 18.16 80.86 24.69 83.14 22.03 82.25 3.55"/>'
          '</clipPath>'
          '<g clip-path="url(#i)">'
          '<path d="m59.09 7.55c-5.22 1.85-5.74-1.42-5.74-1.42-2.83 1.41-0.97 4.45-0.97 4.45s-2.87-0.21-4.1 2.27z" fill="none" stroke="#402720" stroke-miterlimit="10" stroke-width="2"/>'
          '</g>'
          '</g>'
          '</svg>');
      expect(loaded.objects[0]!.clipPath!.constructorType, 'Polygon');
      expect(loaded.objects[0]!.clipPath!.clipPath!.constructorType, 'Rect');
    });

    test('parseSVGFromString with missing clippath', () async {
      final loaded = await loadSVGFromString(
          '<svg viewBox="0 0 128 128" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink">'
          '<g clip-path="url(#i)">'
          '<path d="m59.09 7.55c-5.22 1.85-5.74-1.42-5.74-1.42z" fill="none" stroke="#402720" stroke-miterlimit="10" stroke-width="2"/>'
          '</g>'
          '</svg>');
      expect(loaded.objects[0]!.getProperty('clipPath'), isNull);
    });

    test('parseSVGFromString with empty <style/>', () async {
      final loaded = await loadSVGFromString(
          '<svg viewBox="0 0 128 128" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink">'
          '  <style/>  <rect width="10" height="10" /></svg>');
      expect(loaded.objects[0]!.constructorType, 'Rect');
    });

    test('parseSVGFromString with empty <use/>', () async {
      final loaded = await loadSVGFromString(
          '<svg viewBox="0 0 128 128" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink">'
          '<use/><rect width="10" height="10" /></svg>');
      expect(loaded.objects[0]!.constructorType, 'Rect');
    });

    test('parseSVGFromString with <use/> having base64 image href', () async {
      final loaded = await loadSVGFromString(
          '<svg viewBox="0 0 128 128" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink">'
          '<defs>'
          '<image id="image" x="0" y="0" width="4346.7" height="4346.7" xlink:href="data:image/gif;base64,R0lGODlhAQABAIAAAAAAAP///yH5BAEAAAAALAAAAAABAAEAAAIBRAA7"/>'
          '</defs>'
          '<use xlink:href="#image"/>'
          '<rect width="10" height="10" />'
          '</svg>');
      expect(loaded.objects[0]!.constructorType, 'Image');
    });
  });
}
