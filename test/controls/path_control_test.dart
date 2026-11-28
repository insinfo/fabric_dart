// Port of fabric.js `src/controls/pathControl.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/canvas/canvas.dart';
import 'package:fabric_dart/src/controls/path_control.dart';
import 'package:fabric_dart/src/event_type_defs.dart';
import 'package:fabric_dart/src/observable.dart';
import 'package:fabric_dart/src/shapes/path.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

import '../support/dom_events.dart';

web.MouseEvent _mouse(String type, int x, int y) =>
    web.MouseEvent(type, web.MouseEventInit(clientX: x, clientY: y));

void main() {
  group('pathControls', () {
    test('should fire events', () {
      final path = Path('M 50 50 C 150 100, 50 100, 50 150');
      path.controls = createPathControls(path);
      expect(path.controls.keys.toList(), [
        'c_0_M',
        'c_1_C',
        'c_1_C_CP_1',
        'c_1_C_CP_2',
      ]);
      final canvas = Canvas();
      canvas.add([path]);
      canvas.setActiveObject(path);
      final spyModifyPath = <FabricEvent>[];
      final spyModified = <FabricEvent>[];
      path.on('modifyPath', (e) => spyModifyPath.add(e));
      path.on('modified', (e) => spyModified.add(e));
      dispatchChecked(
          canvas.getSelectionElement(), _mouse('mousedown', 50, 50));
      canvas.$setupCurrentTransform(_mouse('mousedown', 50, 50), path, true);
      dispatchChecked(web.document, _mouse('mousemove', 55, 55));
      dispatchChecked(web.document, _mouse('mouseup', 55, 55));

      // TS `toHaveBeenCalledWith(expect.objectContaining({...}))`
      bool calledWith(int commandIndex, int pointIndex) =>
          spyModifyPath.any((e) =>
              e['commandIndex'] == commandIndex &&
              e['pointIndex'] == pointIndex &&
              (e['transform'] as Transform).action == 'modifyPath');

      expect(calledWith(0, 1), isTrue);

      dispatchChecked(
          canvas.getSelectionElement(), _mouse('mousedown', 50, 150));
      canvas.$setupCurrentTransform(_mouse('mousedown', 50, 150), path, true);
      dispatchChecked(web.document, _mouse('mousemove', 55, 155));
      dispatchChecked(web.document, _mouse('mouseup', 55, 155));

      expect(calledWith(1, 5), isTrue);
    });
  });
}
