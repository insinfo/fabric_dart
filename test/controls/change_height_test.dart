// Port of fabric.js `src/controls/changeHeight.test.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/canvas/canvas.dart';
import 'package:fabric_dart/src/controls/change_width.dart';
import 'package:fabric_dart/src/event_type_defs.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:fabric_dart/src/shapes/rect.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

import '../support/transform.dart';

/// TS `vi.spyOn(target, '_set').mockImplementation(function () { return this; })`.
class _NoSetRect extends Rect {
  _NoSetRect(super.options);

  bool mockSet = false;

  @override
  dynamic $set(String key, Object? value) {
    if (mockSet) return this;
    return super.$set(key, value);
  }
}

void main() {
  group('changeHeight', () {
    late Canvas canvas;
    late Rect target;
    late Transform transform;
    late web.Event eventData;

    Transform prepareTransform(FabricObject target, String corner) {
      final origin = canvas.$getOriginFromCorner(target, corner);
      return createPartialTransform(target,
          corner: corner, originX: origin.x, originY: origin.y);
    }

    setUp(() {
      canvas = Canvas();
      target = Rect({'left': 50, 'top': 50, 'width': 100, 'height': 100});
      canvas.add([target]);
      // TS `eventData = {}`
      eventData = web.MouseEvent('mousemove');
      transform = prepareTransform(target, 'mb');
    });

    tearDown(() {
      canvas.off();
      canvas.clear();
    });

    test('changeHeight changes the height', () {
      expect(target.height, 100);
      final changed = changeHeight(eventData, transform, 300, 200);
      expect(changed, isTrue);
      expect(target.height, 199.5);
      expect(target.top, 99.75);
      expect(target.left, 50);
    });

    test('changeHeight changes the height with decimals', () {
      expect(target.height, 100);
      final changed = changeHeight(eventData, transform, 300, 200.2);
      expect(changed, isTrue);
      expect(target.height, 199.7);
      expect(target.top, 99.85);
      expect(target.left, 50);
    });

    test('changeHeight does not change the height', () {
      final target = _NoSetRect({'width': 100, 'height': 100, 'canvas': canvas})
        ..mockSet = true;
      expect(target.height, 100);
      final changed = changeHeight(
          eventData, Transform.from(transform)..target = target, 300, 200);
      expect(changed, isFalse);
      expect(target.height, 100);
      expect(target.left, 0);
      expect(target.top, 0);
    });

    test("changeHeight does not change the height of target's other side", () {
      expect(target.height, 100);
      final changed =
          changeHeight(eventData, prepareTransform(target, 'mt'), 300, 200);
      expect(changed, isFalse);
      expect(target.height, 100);
      final changed2 =
          changeHeight(eventData, prepareTransform(target, 'mb'), 300, -200);
      expect(changed2, isFalse);
      expect(target.height, 100);
      expect(target.left, 50);
      expect(target.top, 50);
    });

    test('changeHeight changes the height with centered transform', () {
      transform.originX = 'center';
      transform.originY = 'center';
      expect(target.height, 100);
      changeHeight(eventData, transform, 300, 200);
      expect(target.height, 299);
      expect(target.left, 50);
      expect(target.top, 50);
    });

    test('changeHeight changes the height with big strokeWidth', () {
      transform.target.strokeWidth = 15;
      changeHeight(eventData, transform, 300, 200);
      expect(target.height, 192.5);
    });

    test(
        'changeHeight changes the height with big strokeWidth and strokeUniform',
        () {
      transform.target.strokeWidth = 15;
      transform.target.strokeUniform = true;
      changeHeight(eventData, transform, 300, 200);
      expect(target.height, 192.5);
    });

    test(
        'changeHeight changes the height with big strokeWidth and strokeUniform + scaling',
        () {
      transform.target.strokeWidth = 15;
      transform.target.strokeUniform = true;
      transform.target.scaleY = 3;
      changeHeight(eventData, transform, 300, 200);
      expect(target.height.ceil(), 98);
    });

    test('changeHeight changes the height with big strokeWidth + scaling', () {
      transform.target.strokeWidth = 15;
      transform.target.scaleY = 3;
      changeHeight(eventData, transform, 300, 200);
      expect(target.height.ceil(), 93);
    });

    test('changeHeight will fire events on canvas and target resizing', () {
      target.canvas?.on('object:resizing', (options) {
        expect(options.target, same(target));
      });
      var resized = false;
      target.on('resizing', (options) {
        expect(
            options.data.keys, unorderedEquals(['e', 'transform', 'pointer']));
        expect(options['e'], same(eventData));
        expect(options['transform'], same(transform));
        expect((options['pointer'] as Point).eq(Point(300, 200)), isTrue);
        resized = true;
      });
      changeHeight(eventData, transform, 300, 200);
      expect(resized, isTrue);
    });
  });
}
