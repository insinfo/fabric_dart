// Port of fabric.js `src/controls/changeWidth.test.ts`.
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
  group('changeWidth', () {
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
      transform = prepareTransform(target, 'mr');
    });

    tearDown(() {
      canvas.off();
      canvas.clear();
    });

    test('changeWidth changes the width', () {
      expect(target.width, 100);
      final changed = changeWidth(eventData, transform, 200, 300);
      expect(changed, isTrue);
      expect(target.width, 199.5);
      expect(target.left, 99.75);
      expect(target.top, 50);
    });

    test('changeWidth changes the width with decimals', () {
      expect(target.width, 100);
      final changed = changeWidth(eventData, transform, 200.2, 300);
      expect(changed, isTrue);
      expect(target.width, 199.7);
      expect(target.left, 99.85);
      expect(target.top, 50);
    });

    test('changeWidth does not change the width', () {
      final target = _NoSetRect({'width': 100, 'height': 100, 'canvas': canvas})
        ..mockSet = true;
      expect(target.width, 100);
      final changed = changeWidth(
          eventData, Transform.from(transform)..target = target, 200, 300);
      expect(changed, isFalse);
      expect(target.width, 100);
      expect(target.left, 0);
      expect(target.top, 0);
    });

    test("changeWidth does not change the width of target's other side", () {
      expect(target.width, 100);
      final changed =
          changeWidth(eventData, prepareTransform(target, 'ml'), 200, 300);
      expect(changed, isFalse);
      expect(target.width, 100);
      final changed2 =
          changeWidth(eventData, prepareTransform(target, 'mr'), -200, 300);
      expect(changed2, isFalse);
      expect(target.width, 100);
      expect(target.left, 50);
      expect(target.top, 50);
    });

    test('changeWidth changes the width with centered transform', () {
      transform.originX = 'center';
      transform.originY = 'center';
      expect(target.width, 100);
      changeWidth(eventData, transform, 200, 300);
      expect(target.width, 299);
      expect(target.left, 50);
      expect(target.top, 50);
    });

    test('changeWidth changes the width with big strokeWidth', () {
      transform.target.strokeWidth = 15;
      changeWidth(eventData, transform, 200, 300);
      expect(target.width, 192.5);
    });

    test('changeWidth changes the width with big strokeWidth and strokeUniform',
        () {
      transform.target.strokeWidth = 15;
      transform.target.strokeUniform = true;
      changeWidth(eventData, transform, 200, 300);
      expect(target.width, 192.5);
    });

    test(
        'changeWidth changes the width with big strokeWidth and strokeUniform + scaling',
        () {
      transform.target.strokeWidth = 15;
      transform.target.strokeUniform = true;
      transform.target.scaleX = 3;
      changeWidth(eventData, transform, 200, 300);
      expect(target.width.ceil(), 98);
    });

    test('changeWidth changes the width with big strokeWidth + scaling', () {
      transform.target.strokeWidth = 15;
      transform.target.scaleX = 3;
      changeWidth(eventData, transform, 200, 300);
      expect(target.width.ceil(), 93);
    });

    test('changeWidth will fire events on canvas and target resizing', () {
      target.canvas?.on('object:resizing', (options) {
        expect(options.target, same(target));
      });
      var resized = false;
      target.on('resizing', (options) {
        expect(
            options.data.keys, unorderedEquals(['e', 'transform', 'pointer']));
        expect(options['e'], same(eventData));
        expect(options['transform'], same(transform));
        expect((options['pointer'] as Point).eq(Point(200, 300)), isTrue);
        resized = true;
      });
      changeWidth(eventData, transform, 200, 300);
      expect(resized, isTrue);
    });
  });
}
