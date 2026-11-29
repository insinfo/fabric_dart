// Port of fabric.js `packages/gradient-controls/src/linearGradientControls.ts`.
//
// PORT NOTE: TS `options: Partial<Control>` -> `Map<String, dynamic>` (the
// `Control` constructor options).

import '../../controls/control.dart';
import '../../controls/control_rendering.dart';
import '../../gradient/gradient.dart';
import 'linear_gradient_handlers.dart';

Map<String, Control> createLinearGradientControls(
  Gradient gradient, [
  Map<String, dynamic> options = const {},
]) {
  final controls = <String, Control>{};
  controls['lgp_1'] = Control({
    ...options,
    'positionHandler': linearGradientCoordPositionHandlerGenerator(gradient, 1),
    'actionHandler': linearGradientCoordsActionHandlerGenerator(gradient, 1),
    'render': linearGradientControlLineRender(gradient),
  });
  gradient.colorStops.asMap().forEach((index, colorStop) {
    controls['lgo_$index'] = Control({
      ...options,
      'positionHandler': linearGradientColorPositionHandlerGenerator(
        gradient,
        index,
      ),
      'actionHandler':
          linearGradientColorActionHandlerGenerator(gradient, index),
    });
  });

  controls['lgp_2'] = Control({
    ...options,
    'positionHandler': linearGradientCoordPositionHandlerGenerator(gradient, 2),
    'actionHandler': linearGradientCoordsActionHandlerGenerator(gradient, 2),
    'render': renderCircleControl,
  });
  return controls;
}
