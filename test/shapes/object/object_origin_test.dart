// Port of fabric.js `src/shapes/Object/ObjectOrigin.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/controls/control.dart';
import 'package:fabric_dart/src/controls/util.dart';
import 'package:fabric_dart/src/event_type_defs.dart';
import 'package:fabric_dart/src/point.dart';
import 'package:fabric_dart/src/shapes/rect.dart';
import 'package:fabric_dart/src/util/misc/object_transforms.dart';
import 'package:test/test.dart';

import '../../support/matchers.dart';

void main() {
  group('fabric.ObjectOrigins', () {
    const rectOptions = <String, dynamic>{
      'originX': 'left',
      'originY': 'top',
      'left': 35,
      'top': 45,
      'width': 20,
      'height': 40,
      'fill': 'rgb(0,0,0)',
      'strokeWidth': 2,
      'angle': 0,
      'scaleX': 2,
      'scaleY': 2,
    };

    Point normalizePoint(
      Rect target,
      Point point, [
      Object? originX,
      Object? originY,
    ]) {
      target.controls = {
        'test': Control({
          'offsetX': 0,
          'offsetY': 0,
        }),
      };
      // TS passes a partial Transform `{ target, corner: 'test' }`; the Dart
      // Transform requires every field, the extra ones are not read.
      final saved = saveObjectTransform(target);
      return getLocalPoint(
        Transform(
          target: target,
          action: 'drag',
          corner: 'test',
          scaleX: target.scaleX,
          scaleY: target.scaleY,
          skewX: target.skewX,
          skewY: target.skewY,
          offsetX: 0,
          offsetY: 0,
          originX: target.originX,
          originY: target.originY,
          ex: 0,
          ey: 0,
          lastX: 0,
          lastY: 0,
          theta: 0,
          width: target.width,
          height: target.height,
          shiftKey: false,
          altKey: false,
          original: TransformOriginal.fromMap(saved,
              originX: target.originX, originY: target.originY),
        ),
        originX,
        originY,
        point.x,
        point.y,
      );
    }

    test('getCenterPoint', () {
      final rect = Rect(rectOptions);
      final p = rect.getCenterPoint();
      expect(p, equalsPoint(57, 87));
    });

    test('translateToCenterPoint', () {
      final rect = Rect(rectOptions);
      Point p;
      final point = Point(15, 20);

      p = rect.translateToCenterPoint(point, 'center', 'center');
      expect(p, equalsPoint(15, 20));

      p = rect.translateToCenterPoint(point, 'center', 'center');
      expect(p, equalsPoint(15, 20));

      p = rect.translateToCenterPoint(point, 'center', 'top');
      expect(p, equalsPoint(15, 62));

      p = rect.translateToCenterPoint(point, 'center', 'bottom');
      expect(p, equalsPoint(15, -22));

      p = rect.translateToCenterPoint(point, 'left', 'center');
      expect(p, equalsPoint(37, 20));

      p = rect.translateToCenterPoint(point, 'left', 'top');
      expect(p, equalsPoint(37, 62));

      p = rect.translateToCenterPoint(point, 'left', 'bottom');
      expect(p, equalsPoint(37, -22));

      p = rect.translateToCenterPoint(point, 'right', 'center');
      expect(p, equalsPoint(-7, 20));

      p = rect.translateToCenterPoint(point, 'right', 'top');
      expect(p, equalsPoint(-7, 62));

      p = rect.translateToCenterPoint(point, 'right', 'bottom');
      expect(p, equalsPoint(-7, -22));
    });

    test('translateToCenterPointRotated', () {
      final rect = Rect(rectOptions);
      Point p;
      final point = Point(15, 20);
      rect.angle = 35;

      p = rect.translateToCenterPoint(point, 'center', 'center');
      expect(p, equalsPoint(15, 20));

      p = rect.translateToCenterPoint(point, 'center', 'top');
      expect(p, equalsPoint(-9.090210326743936, 54.40438586013766));

      p = rect.translateToCenterPoint(point, 'center', 'bottom');
      expect(p, equalsPoint(39.090210326743936, -14.404385860137658));

      p = rect.translateToCenterPoint(point, 'left', 'center');
      expect(p, equalsPoint(33.02134497435782, 32.61868159972301));

      p = rect.translateToCenterPoint(point, 'left', 'top');
      expect(p, equalsPoint(8.931134647613884, 67.02306745986067));

      p = rect.translateToCenterPoint(point, 'left', 'bottom');
      expect(p, equalsPoint(57.11155530110176, -1.7857042604146471));

      p = rect.translateToCenterPoint(point, 'right', 'center');
      expect(p, equalsPoint(-3.0213449743578202, 7.381318400276987));

      p = rect.translateToCenterPoint(point, 'right', 'top');
      expect(p, equalsPoint(-27.11155530110176, 41.78570426041465));

      p = rect.translateToCenterPoint(point, 'right', 'bottom');
      expect(p, equalsPoint(21.068865352386116, -27.02306745986067));
    });

    test('translateToOriginPoint', () {
      final rect = Rect(rectOptions);
      Point p;
      final point = Point(15, 20);

      p = rect.translateToOriginPoint(point, 'center', 'center');
      expect(p, equalsPoint(15, 20));

      p = rect.translateToOriginPoint(point, 'center', 'top');
      expect(p, equalsPoint(15, -22));

      p = rect.translateToOriginPoint(point, 'center', 'bottom');
      expect(p, equalsPoint(15, 62));

      p = rect.translateToOriginPoint(point, 'left', 'center');
      expect(p, equalsPoint(-7, 20));

      p = rect.translateToOriginPoint(point, 'left', 'top');
      expect(p, equalsPoint(-7, -22));

      p = rect.translateToOriginPoint(point, 'left', 'bottom');
      expect(p, equalsPoint(-7, 62));

      p = rect.translateToOriginPoint(point, 'right', 'center');
      expect(p, equalsPoint(37, 20));

      p = rect.translateToOriginPoint(point, 'right', 'top');
      expect(p, equalsPoint(37, -22));

      p = rect.translateToOriginPoint(point, 'right', 'bottom');
      expect(p, equalsPoint(37, 62));
    });

    test('translateToOriginPointRotated', () {
      final rect = Rect(rectOptions);
      Point p;
      final point = Point(15, 20);
      rect.angle = 35;

      p = rect.translateToOriginPoint(point, 'center', 'center');
      expect(p, equalsPoint(15, 20));

      p = rect.translateToOriginPoint(point, 'center', 'top');
      expect(p, equalsPoint(39.090210326743936, -14.404385860137658));

      p = rect.translateToOriginPoint(point, 'center', 'bottom');
      expect(p, equalsPoint(-9.090210326743936, 54.40438586013766));

      p = rect.translateToOriginPoint(point, 'left', 'center');
      expect(p, equalsPoint(-3.0213449743578202, 7.381318400276987));

      p = rect.translateToOriginPoint(point, 'left', 'top');
      expect(p, equalsPoint(21.068865352386116, -27.02306745986067));

      p = rect.translateToOriginPoint(point, 'left', 'bottom');
      expect(p, equalsPoint(-27.11155530110176, 41.78570426041465));

      p = rect.translateToOriginPoint(point, 'right', 'center');
      expect(p, equalsPoint(33.02134497435782, 32.61868159972301));

      p = rect.translateToOriginPoint(point, 'right', 'top');
      expect(p, equalsPoint(57.11155530110176, -1.7857042604146471));

      p = rect.translateToOriginPoint(point, 'right', 'bottom');
      expect(p, equalsPoint(8.931134647613884, 67.02306745986067));
    });

    test('getLocalPoint', () {
      final rect = Rect(rectOptions);
      Point p;
      final point = Point(15, 20);

      p = normalizePoint(rect, point, 'center', 'center');
      expect(p, equalsPoint(-42, -67));

      p = normalizePoint(rect, point, 'center', 'top');
      expect(p, equalsPoint(-42, -25));

      p = normalizePoint(rect, point, 'center', 'bottom');
      expect(p, equalsPoint(-42, -109));

      p = normalizePoint(rect, point, 'left', 'center');
      expect(p, equalsPoint(-20, -67));

      p = normalizePoint(rect, point, 'left', 'top');
      expect(p, equalsPoint(-20, -25));

      p = normalizePoint(rect, point, 'left', 'bottom');
      expect(p, equalsPoint(-20, -109));

      p = normalizePoint(rect, point, 'right', 'center');
      expect(p, equalsPoint(-64, -67));

      p = normalizePoint(rect, point, 'right', 'top');
      expect(p, equalsPoint(-64, -25));

      p = normalizePoint(rect, point, 'right', 'bottom');
      expect(p, equalsPoint(-64, -109));

      p = normalizePoint(rect, point);
      expect(p, equalsPoint(-20, -25));
    });

    test('getLocalPoint rotated', () {
      final rect = Rect(rectOptions);
      Point p;
      final point = Point(15, 20);
      rect.angle = 35;

      p = normalizePoint(rect, point, 'center', 'center');
      expect(p, equalsPoint(-52.72245179455599, -51.00727238020387));

      p = normalizePoint(rect, point, 'center', 'top');
      expect(p, equalsPoint(-52.72245179455599, -9.007272380203872));

      p = normalizePoint(rect, point, 'center', 'bottom');
      expect(p, equalsPoint(-52.72245179455599, -93.00727238020387));

      p = normalizePoint(rect, point, 'left', 'center');
      expect(p, equalsPoint(-30.722451794555987, -51.00727238020387));

      p = normalizePoint(rect, point, 'left', 'top');
      expect(p, equalsPoint(-30.722451794555987, -9.007272380203872));

      p = normalizePoint(rect, point, 'left', 'bottom');
      expect(p, equalsPoint(-30.722451794555987, -93.00727238020387));

      p = normalizePoint(rect, point, 'right', 'center');
      expect(p, equalsPoint(-74.722451794556, -51.00727238020387));

      p = normalizePoint(rect, point, 'right', 'top');
      expect(p, equalsPoint(-74.722451794556, -9.007272380203872));

      p = normalizePoint(rect, point, 'right', 'bottom');
      expect(p, equalsPoint(-74.722451794556, -93.00727238020387));

      p = normalizePoint(rect, point);
      expect(p, equalsPoint(-58.791317146942106, -3.9842049203432026));
    });

    test('translateToCenterPoint with numeric origins', () {
      final rect = Rect(rectOptions);
      Point p;
      final point = Point(15, 20);

      p = rect.translateToCenterPoint(point, 0.5, 0.5);
      expect(p, equalsPoint(15, 20));

      p = rect.translateToCenterPoint(point, 0.5, 0.5);
      expect(p, equalsPoint(15, 20));

      p = rect.translateToCenterPoint(point, 0.5, 0);
      expect(p, equalsPoint(15, 62));

      p = rect.translateToCenterPoint(point, 0.5, 1);
      expect(p, equalsPoint(15, -22));

      p = rect.translateToCenterPoint(point, 0, 0.5);
      expect(p, equalsPoint(37, 20));

      p = rect.translateToCenterPoint(point, 0, 0);
      expect(p, equalsPoint(37, 62));

      p = rect.translateToCenterPoint(point, 0, 1);
      expect(p, equalsPoint(37, -22));

      p = rect.translateToCenterPoint(point, 1, 0.5);
      expect(p, equalsPoint(-7, 20));

      p = rect.translateToCenterPoint(point, 1, 0);
      expect(p, equalsPoint(-7, 62));

      p = rect.translateToCenterPoint(point, 1, 1);
      expect(p, equalsPoint(-7, -22));
    });

    test('translateToCenterPointRotated with numeric origins', () {
      final rect = Rect(rectOptions);
      Point p;
      final point = Point(15, 20);
      rect.angle = 35;

      p = rect.translateToCenterPoint(point, 0.5, 0.5);
      expect(p, equalsPoint(15, 20));

      p = rect.translateToCenterPoint(point, 0.5, 0);
      expect(p, equalsPoint(-9.090210326743936, 54.40438586013766));

      p = rect.translateToCenterPoint(point, 0.5, 1);
      expect(p, equalsPoint(39.090210326743936, -14.404385860137658));

      p = rect.translateToCenterPoint(point, 0, 0.5);
      expect(p, equalsPoint(33.02134497435782, 32.61868159972301));

      p = rect.translateToCenterPoint(point, 0, 0);
      expect(p, equalsPoint(8.931134647613884, 67.02306745986067));

      p = rect.translateToCenterPoint(point, 0, 1);
      expect(p, equalsPoint(57.11155530110176, -1.7857042604146471));

      p = rect.translateToCenterPoint(point, 1, 0.5);
      expect(p, equalsPoint(-3.0213449743578202, 7.381318400276987));

      p = rect.translateToCenterPoint(point, 1, 0);
      expect(p, equalsPoint(-27.11155530110176, 41.78570426041465));

      p = rect.translateToCenterPoint(point, 1, 1);
      expect(p, equalsPoint(21.068865352386116, -27.02306745986067));
    });

    test('translateToOriginPoint with numeric origins', () {
      final rect = Rect(rectOptions);
      Point p;
      final point = Point(15, 20);

      p = rect.translateToOriginPoint(point, 0.5, 0.5);
      expect(p, equalsPoint(15, 20));

      p = rect.translateToOriginPoint(point, 0.5, 0);
      expect(p, equalsPoint(15, -22));

      p = rect.translateToOriginPoint(point, 0.5, 1);
      expect(p, equalsPoint(15, 62));

      p = rect.translateToOriginPoint(point, 0, 0.5);
      expect(p, equalsPoint(-7, 20));

      p = rect.translateToOriginPoint(point, 0, 0);
      expect(p, equalsPoint(-7, -22));

      p = rect.translateToOriginPoint(point, 0, 1);
      expect(p, equalsPoint(-7, 62));

      p = rect.translateToOriginPoint(point, 1, 0.5);
      expect(p, equalsPoint(37, 20));

      p = rect.translateToOriginPoint(point, 1, 0);
      expect(p, equalsPoint(37, -22));

      p = rect.translateToOriginPoint(point, 1, 1);
      expect(p, equalsPoint(37, 62));
    });

    test('translateToOriginPointRotated with numeric origins', () {
      final rect = Rect(rectOptions);
      Point p;
      final point = Point(15, 20);
      rect.angle = 35;

      p = rect.translateToOriginPoint(point, 0.5, 0.5);
      expect(p, equalsPoint(15, 20));

      p = rect.translateToOriginPoint(point, 0.5, 0);
      expect(p, equalsPoint(39.090210326743936, -14.404385860137658));

      p = rect.translateToOriginPoint(point, 0.5, 1);
      expect(p, equalsPoint(-9.090210326743936, 54.40438586013766));

      p = rect.translateToOriginPoint(point, 0, 0.5);
      expect(p, equalsPoint(-3.0213449743578202, 7.381318400276987));

      p = rect.translateToOriginPoint(point, 0, 0);
      expect(p, equalsPoint(21.068865352386116, -27.02306745986067));

      p = rect.translateToOriginPoint(point, 0, 1);
      expect(p, equalsPoint(-27.11155530110176, 41.78570426041465));

      p = rect.translateToOriginPoint(point, 1, 0.5);
      expect(p, equalsPoint(33.02134497435782, 32.61868159972301));

      p = rect.translateToOriginPoint(point, 1, 0);
      expect(p, equalsPoint(57.11155530110176, -1.7857042604146471));

      p = rect.translateToOriginPoint(point, 1, 1);
      expect(p, equalsPoint(8.931134647613884, 67.02306745986067));
    });

    test('normalizePoint with numeric origins', () {
      final rect = Rect(rectOptions);
      Point p;
      final point = Point(15, 20);

      p = normalizePoint(rect, point, 0.5, 0.5);
      expect(p, equalsPoint(-42, -67));

      p = normalizePoint(rect, point, 0.5, 0);
      expect(p, equalsPoint(-42, -25));

      p = normalizePoint(rect, point, 0.5, 1);
      expect(p, equalsPoint(-42, -109));

      p = normalizePoint(rect, point, 0, 0.5);
      expect(p, equalsPoint(-20, -67));

      p = normalizePoint(rect, point, 0, 0);
      expect(p, equalsPoint(-20, -25));

      p = normalizePoint(rect, point, 0, 1);
      expect(p, equalsPoint(-20, -109));

      p = normalizePoint(rect, point, 1, 0.5);
      expect(p, equalsPoint(-64, -67));

      p = normalizePoint(rect, point, 1, 0);
      expect(p, equalsPoint(-64, -25));

      p = normalizePoint(rect, point, 1, 1);
      expect(p, equalsPoint(-64, -109));

      p = normalizePoint(rect, point);
      expect(p, equalsPoint(-20, -25));
    });

    test('toLocalPointRotated with numeric origins', () {
      final rect = Rect(rectOptions);
      Point p;
      final point = Point(15, 20);
      rect.angle = 35;

      p = normalizePoint(rect, point, 0.5, 0.5);
      expect(p, equalsPoint(-52.72245179455599, -51.00727238020387));

      p = normalizePoint(rect, point, 0.5, 0);
      expect(p, equalsPoint(-52.72245179455599, -9.007272380203872));

      p = normalizePoint(rect, point, 0.5, 1);
      expect(p, equalsPoint(-52.72245179455599, -93.00727238020387));

      p = normalizePoint(rect, point, 0, 0.5);
      expect(p, equalsPoint(-30.722451794555987, -51.00727238020387));

      p = normalizePoint(rect, point, 0, 0);
      expect(p, equalsPoint(-30.722451794555987, -9.007272380203872));

      p = normalizePoint(rect, point, 0, 1);
      expect(p, equalsPoint(-30.722451794555987, -93.00727238020387));

      p = normalizePoint(rect, point, 1, 0.5);
      expect(p, equalsPoint(-74.722451794556, -51.00727238020387));

      p = normalizePoint(rect, point, 1, 0);
      expect(p, equalsPoint(-74.722451794556, -9.007272380203872));

      p = normalizePoint(rect, point, 1, 1);
      expect(p, equalsPoint(-74.722451794556, -93.00727238020387));

      p = normalizePoint(rect, point);
      expect(p, equalsPoint(-58.791317146942106, -3.9842049203432026));
    });
  });
}
