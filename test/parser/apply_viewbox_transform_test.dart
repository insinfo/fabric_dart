// Port of fabric.js `src/parser/applyViewboxTransform.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/parser/apply_viewbox_transform.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

/// Local copy of `test/utils.ts#createSVGElement`.
web.Element createSVGElement(String tag,
    [Map<String, Object> attrs = const {}]) {
  final el = web.document.createElementNS('http://www.w3.org/2000/svg', tag);
  attrs.forEach((key, value) => el.setAttribute(key, '$value'));
  return el;
}

void main() {
  group('applyViewboxTransform()', () {
    test('return empty object for non-viewBox elements', () {
      final element = web.document.createElement('rect');
      final result = applyViewboxTransform(element);
      expect(result, equals({}));
    });

    test('return empty object for unsupported elements', () {
      final element = web.document.createElement('circle');
      final result = applyViewboxTransform(element);
      expect(result, equals({}));
    });

    test('handle missing viewBox with valid dimensions', () {
      final element = createSVGElement('svg', {
        'width': '100',
        'height': '200',
      });

      final result = applyViewboxTransform(element);

      expect(
          result,
          equals({
            'width': 100,
            'height': 200,
          }));
    });

    test('handle missing viewBox and missing dimensions', () {
      final element = createSVGElement('svg');

      final result = applyViewboxTransform(element);

      expect(
          result,
          equals({
            'width': 0,
            'height': 0,
          }));
    });

    test('handle missing viewBox with percentage dimensions', () {
      final element = createSVGElement('svg', {
        'width': '100%',
        'height': '100%',
      });

      final result = applyViewboxTransform(element);

      expect(
          result,
          equals({
            'width': 0,
            'height': 0,
          }));
    });

    test('handle x/y translation for missing viewBox', () {
      final parent = createSVGElement('svg');
      final element = createSVGElement('symbol', {
        'x': '10',
        'y': '20',
        'width': '100',
        'height': '200',
      });
      parent.appendChild(element);

      final result = applyViewboxTransform(element);

      expect(
          result,
          equals({
            'width': 100,
            'height': 200,
          }));
      expect(element.getAttribute('transform'), contains('translate(10 20)'));
      expect(element.hasAttribute('x'), false);
      expect(element.hasAttribute('y'), false);
    });

    test('handles invalid viewBox with 3 values', () {
      final element = createSVGElement('svg', {
        'viewBox': '0 0 408',
        'width': '100',
        'height': '200',
      });

      final result = applyViewboxTransform(element);

      expect(
          result,
          equals({
            'width': 100,
            'height': 200,
          }));
    });

    test('handle invalid viewBox with malformed values', () {
      final element = createSVGElement('svg', {
        'viewBox': 'invalid values here',
        'width': '100',
        'height': '200',
      });

      final result = applyViewboxTransform(element);

      expect(
          result,
          equals({
            'width': 100,
            'height': 200,
          }));
    });

    test('handle empty viewBox', () {
      final element = createSVGElement('svg', {
        'viewBox': '',
        'width': '100',
        'height': '200',
      });

      final result = applyViewboxTransform(element);

      expect(
          result,
          equals({
            'width': 100,
            'height': 200,
          }));
    });

    test('parse valid viewBox with dimensions', () {
      final element = createSVGElement('svg', {
        'viewBox': '0 0 100 50',
        'width': '200',
        'height': '100',
      });

      final result = applyViewboxTransform(element);

      expect(
          result,
          equals({
            'width': 200,
            'height': 100,
            'minX': -0,
            'minY': -0,
            'viewBoxWidth': 100,
            'viewBoxHeight': 50,
          }));
    });

    test('parse valid viewBox without dimensions', () {
      final element = createSVGElement('svg', {
        'viewBox': '10 20 100 50',
      });

      final result = applyViewboxTransform(element);

      expect(
          result,
          equals({
            'width': 100,
            'height': 50,
            'minX': -10,
            'minY': -20,
            'viewBoxWidth': 100,
            'viewBoxHeight': 50,
          }));
    });

    test('handle negative viewBox values', () {
      final element = createSVGElement('svg', {
        'viewBox': '-10 -20 100 50',
        'width': '200',
        'height': '100',
      });

      final result = applyViewboxTransform(element);

      expect(
          result,
          equals({
            'width': 200,
            'height': 100,
            'minX': 10,
            'minY': 20,
            'viewBoxWidth': 100,
            'viewBoxHeight': 50,
          }));
    });

    test('handle decimal viewBox values', () {
      final element = createSVGElement('svg', {
        'viewBox': '0.5 1.5 100.5 50.5',
        'width': '200',
        'height': '100',
      });

      final result = applyViewboxTransform(element);

      expect(
          result,
          equals({
            'width': 200,
            'height': 100,
            'minX': -0.5,
            'minY': -1.5,
            'viewBoxWidth': 100.5,
            'viewBoxHeight': 50.5,
          }));
    });

    test('not generate transform for identity case', () {
      final element = createSVGElement('svg', {
        'viewBox': '0 0 100 50',
        'width': '100',
        'height': '50',
      });

      final result = applyViewboxTransform(element);

      expect(
          result,
          equals({
            'width': 100,
            'height': 50,
            'minX': -0,
            'minY': -0,
            'viewBoxWidth': 100,
            'viewBoxHeight': 50,
          }));
      expect(element.getAttribute('transform'), isNull);
    });

    test('generate transform matrix for scaling', () {
      final element = createSVGElement('svg', {
        'viewBox': '0 0 100 50',
        'width': '200',
        'height': '100',
      });

      applyViewboxTransform(element);

      final gElement = element.querySelector('g');
      expect(gElement, isNotNull);
      expect(
          gElement?.getAttribute('transform'), contains('matrix(2 0 0 2 0 0)'));
    });

    test('generate transform matrix with translation', () {
      final element = createSVGElement('svg', {
        'viewBox': '10 20 100 50',
        'width': '200',
        'height': '100',
      });

      applyViewboxTransform(element);

      final gElement = element.querySelector('g');
      expect(gElement?.getAttribute('transform'),
          contains('matrix(2 0 0 2 -20 -40)'));
    });

    test('handle x/y attributes with viewBox', () {
      final parent = createSVGElement('svg');
      final element = createSVGElement('symbol', {
        'viewBox': '0 0 100 50',
        'width': '200',
        'height': '100',
        'x': '5',
        'y': '10',
      });
      parent.appendChild(element);

      applyViewboxTransform(element);

      expect(element.getAttribute('transform'), contains('translate(5 10)'));
      expect(
          element.getAttribute('transform'), contains('matrix(2 0 0 2 0 0)'));
    });

    test('create g wrapper for svg elements', () {
      final element = createSVGElement('svg', {
        'viewBox': '0 0 100 50',
        'width': '200',
        'height': '100',
      });

      final child = createSVGElement('rect');
      element.appendChild(child);

      applyViewboxTransform(element);

      final gElement = element.querySelector('g');
      expect(gElement, isNotNull);
      expect(gElement?.contains(child), true);
      expect(element.children.length, 1);
      expect(element.children.item(0) == gElement, true);
    });

    test('apply transform directly to non-svg elements', () {
      final element = createSVGElement('symbol', {
        'viewBox': '0 0 100 50',
        'width': '200',
        'height': '100',
        'transform': 'rotate(45)',
      });

      applyViewboxTransform(element);

      expect(element.getAttribute('transform'), contains('rotate(45)'));
      expect(
          element.getAttribute('transform'), contains('matrix(2 0 0 2 0 0)'));
      expect(element.querySelector('g'), isNull);
    });

    test('handle scientific notation in viewBox', () {
      final element = createSVGElement('svg', {
        'viewBox': '1e-2 2e-3 1e2 5e1',
        'width': '200',
        'height': '100',
      });

      final result = applyViewboxTransform(element);

      expect(
          result,
          equals({
            'width': 200,
            'height': 100,
            'minX': -0.01,
            'minY': -0.002,
            'viewBoxWidth': 100,
            'viewBoxHeight': 50,
          }));
    });

    test('viewBox with mixed separators', () {
      final element = createSVGElement('svg', {
        'viewBox': '0,0 100,50',
        'width': '200',
        'height': '100',
      });

      final result = applyViewboxTransform(element);

      expect(result['viewBoxWidth'], 100);
      expect(result['viewBoxHeight'], 50);
    });

    test('handle whitespace in viewBox', () {
      final element = createSVGElement('svg', {
        'viewBox': '  0   0   100   50  ',
        'width': '200',
        'height': '100',
      });

      final result = applyViewboxTransform(element);

      expect(result['viewBoxWidth'], 100);
      expect(result['viewBoxHeight'], 50);
    });
  });
}
