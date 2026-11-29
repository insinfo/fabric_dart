// Port of fabric.js `packages/gradient-controls/src/linearGradientControls.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/controls/control.dart';
import 'package:fabric_dart/src/extensions/gradient_controls/linear_gradient_controls.dart';
import 'package:fabric_dart/src/gradient/gradient.dart';
import 'package:test/test.dart';

void main() {
  group('createLinearGradientControls', () {
    test('returns an object as many controls as necessary', () {
      final gradient = Gradient({
        'type': 'linear',
        // gradientTransform: [1, 0, 0, 2, 50, 40], <-- unsupported yet
        'coords': {
          'x1': 20,
          'x2': 380,
          'y1': 20,
          'y2': 230,
        },
        'colorStops': [
          {
            'offset': 0.2,
            'color': 'red',
          },
          {
            'offset': 0.4,
            'color': 'green',
          },
          {
            'offset': 0.6,
            'color': 'blue',
          },
          {
            'offset': 0.8,
            'color': 'yellow',
          },
        ],
      });
      final controls = createLinearGradientControls(gradient);
      expect(controls, isA<Map<String, Control>>());
      expect(
        controls.keys.toList(),
        containsAll([
          'lgp_1',
          'lgo_0',
          'lgo_1',
          'lgo_2',
          'lgo_3',
          'lgp_2',
        ]),
      );
      for (final control in controls.values) {
        expect(control, isA<Control>());
      }
    });
  });
}
