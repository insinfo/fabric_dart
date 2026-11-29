// Runs in the **BROWSER**. Port of
// tests/selection/multi-selection-in-groups/index.ts.
import 'package:fabric_dart/fabric_dart.dart';

import '../../app/test.dart';

void setup() {
  beforeAll((canvas) async {
    canvas.setDimensions({'width': 450, 'height': 450});

    canvas.preserveObjectStacking = true;
    final circle1 = Circle({'left': 150, 'top': 100, 'radius': 50});
    final g = Group([
      Rect({
        'left': 25,
        'top': 225,
        'width': 50,
        'height': 50,
        'fill': 'red',
        'opacity': 0.3,
      }),
      circle1,
    ], {
      'backgroundColor': 'blue',
      'subTargetCheck': true,
      'interactive': true,
    });
    canvas.add([g]);
    final clone1 = await g.clone() as Group;
    clone1.set({
      'top': clone1.top + 200,
      'left': clone1.left + 200,
      'backgroundColor': 'red',
    });
    final circle2 = clone1.item(1)!;
    canvas.add([clone1]);
    final clone3 = await g.clone() as Group;
    clone3.set({
      'top': clone3.top + 200,
      'backgroundColor': 'yellow',
      'clipPath': Circle({
        'radius': 110,
        'originX': 'center',
        'originY': 'center',
        'group': clone3,
      }),
    });
    clone3.layoutManager.strategy = ClipPathLayout();
    clone3.triggerLayout();
    final circle3 = clone3.item(1)!;
    canvas.add([clone3]);

    final clone4 = await g.clone() as Group;
    clone4.set({
      'left': clone4.left + 200,
      'backgroundColor': 'cyan',
      'clipPath': Circle({
        'radius': 110,
        'originX': 'center',
        'originY': 'center',
        'absolutePositioned': true,
        'left': 250,
        'top': 150,
        'skewX': 20,
      }),
    });
    clone4.layoutManager.strategy = ClipPathLayout();
    clone4.triggerLayout();
    final circle4 = clone4.item(1)!;
    canvas.insertAt(0, [clone4]);

    return {
      'circle1': circle1,
      'circle2': circle2,
      'circle3': circle3,
      'circle4': circle4,
    };
  });
}
