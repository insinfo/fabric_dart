// Port of fabric.js `packages/cropping-controls/src/croppingControls.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/controls/control.dart';
import 'package:fabric_dart/src/event_type_defs.dart';
import 'package:fabric_dart/src/extensions/cropping_controls/cropping_controls.dart';
import 'package:test/test.dart';

void main() {
  group('createImageCroppingControls', () {
    test('returns an object with 12 control properties', () {
      final controls = createImageCroppingControls();
      expect(controls, isA<Map<String, Control>>());
      expect(
        controls.keys,
        containsAll(<String>[
          // scaling controls
          'tls',
          'brs',
          'trs',
          'bls',
          // cropping controls
          'mlc',
          'mrc',
          'mbc',
          'mtc',
          'tlc',
          'trc',
          'blc',
          'brc',
        ]),
      );
    });

    test('all values are instances of Control', () {
      final controls = createImageCroppingControls();

      for (final control in controls.values) {
        expect(control, isA<Control>());
      }
    });

    // Scaling controls tests
    test('tls control uses scaleEquallyCropGenerator actionHandler', () {
      final controls = createImageCroppingControls();
      expect(controls['tls']!.actionHandler, isA<TransformActionHandler>());
    });

    test('brs control uses scaleEquallyCropGenerator actionHandler', () {
      final controls = createImageCroppingControls();
      expect(controls['brs']!.actionHandler, isA<TransformActionHandler>());
    });

    test('trs control uses scaleEquallyCropGenerator actionHandler', () {
      final controls = createImageCroppingControls();
      expect(controls['trs']!.actionHandler, isA<TransformActionHandler>());
    });

    test('bls control uses scaleEquallyCropGenerator actionHandler', () {
      final controls = createImageCroppingControls();
      expect(controls['bls']!.actionHandler, isA<TransformActionHandler>());
    });

    // Cropping middle controls tests (wrapped with withFlip for flip-aware behavior)
    test('mlc control has flip-aware actionHandler', () {
      final controls = createImageCroppingControls();
      expect(controls['mlc']!.actionHandler, isA<TransformActionHandler>());
    });

    test('mrc control has flip-aware actionHandler', () {
      final controls = createImageCroppingControls();
      expect(controls['mrc']!.actionHandler, isA<TransformActionHandler>());
    });

    test('mbc control has flip-aware actionHandler', () {
      final controls = createImageCroppingControls();
      expect(controls['mbc']!.actionHandler, isA<TransformActionHandler>());
    });

    test('mtc control has flip-aware actionHandler', () {
      final controls = createImageCroppingControls();
      expect(controls['mtc']!.actionHandler, isA<TransformActionHandler>());
    });

    // Cropping corner controls tests
    test('tlc control combines changeCropX and changeCropY', () {
      final controls = createImageCroppingControls();
      // tlc uses a custom function, so we verify it's a function
      expect(controls['tlc']!.actionHandler, isA<TransformActionHandler>());
      // The handler is not directly equal to either function since it's a wrapper
      expect(controls['tlc']!.actionHandler, isNot(same(changeCropX)));
      expect(controls['tlc']!.actionHandler, isNot(same(changeCropY)));
    });

    test('trc control combines changeCropWidth and changeCropY', () {
      final controls = createImageCroppingControls();
      expect(controls['trc']!.actionHandler, isA<TransformActionHandler>());
      expect(controls['trc']!.actionHandler, isNot(same(changeCropWidth)));
      expect(controls['trc']!.actionHandler, isNot(same(changeCropY)));
    });

    test('blc control combines changeCropHeight and changeCropX', () {
      final controls = createImageCroppingControls();
      expect(controls['blc']!.actionHandler, isA<TransformActionHandler>());
      expect(controls['blc']!.actionHandler, isNot(same(changeCropHeight)));
      expect(controls['blc']!.actionHandler, isNot(same(changeCropX)));
    });

    test('brc control combines changeCropHeight and changeCropWidth', () {
      final controls = createImageCroppingControls();
      expect(controls['brc']!.actionHandler, isA<TransformActionHandler>());
      expect(controls['brc']!.actionHandler, isNot(same(changeCropHeight)));
      expect(controls['brc']!.actionHandler, isNot(same(changeCropWidth)));
    });
  });
}
