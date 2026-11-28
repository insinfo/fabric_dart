// Port of fabric.js `src/LayoutManager/ActiveSelectionLayoutManager.spec.ts`.
//
// `vi.spyOn(obj, 'method')` is replaced by subclasses recording the calls.
// Spies on `layoutManager.performLayout` are installed by giving the target a
// recording layout manager from the start and clearing the recorded calls
// (same as `mockClear`) before the assertions.
@TestOn('browser')
library;

import 'package:fabric_dart/src/layout_manager/active_selection_layout_manager.dart';
import 'package:fabric_dart/src/layout_manager/layout_manager.dart';
import 'package:fabric_dart/src/layout_manager/types.dart';
import 'package:fabric_dart/src/observable.dart';
import 'package:fabric_dart/src/shapes/active_selection.dart';
import 'package:fabric_dart/src/shapes/group.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:test/test.dart';

import '../support/utils.dart';

class _SpyObject extends FabricObject {
  bool spying = false;
  int onCalls = 0;
  int offCalls = 0;

  @override
  VoidFunction on(String eventName, TEventCallback handler) {
    if (spying) onCalls++;
    return super.on(eventName, handler);
  }

  @override
  void off([String? eventName, TEventCallback? handler]) {
    if (spying) offCalls++;
    super.off(eventName, handler);
  }
}

class _SpyActiveSelection extends ActiveSelection {
  _SpyActiveSelection([super.objects, super.options]);

  bool spying = false;
  int onCalls = 0;

  @override
  VoidFunction on(String eventName, TEventCallback handler) {
    if (spying) onCalls++;
    return super.on(eventName, handler);
  }
}

class _SpyLayoutManager extends LayoutManager {
  final List<LayoutContext> calls = [];

  @override
  void performLayout(LayoutContext context) {
    calls.add(context);
    super.performLayout(context);
  }
}

class _SpyActiveSelectionLayoutManager extends ActiveSelectionLayoutManager {
  final List<LayoutContext> calls = [];

  @override
  void performLayout(LayoutContext context) {
    calls.add(context);
    super.performLayout(context);
  }
}

/// TS `toMatchObject([[{ e, target, trigger, type }], ...])`.
void _expectCalls(List<LayoutContext> calls, Map<String, dynamic> event,
    Group target, List<String> triggers) {
  expect(calls.length, triggers.length);
  for (var i = 0; i < triggers.length; i++) {
    final call = calls[i];
    expect((call.e as FabricEvent).data, same(event));
    expect(call.target, same(target));
    expect(call.trigger, triggers[i]);
    expect(call.type, i == 0 ? 'object_modified' : 'object_modifying');
  }
}

void main() {
  group('ActiveSelectionLayoutManager', () {
    group('onBeforeLayout', () {
      group('triggers', () {
        const triggers = [
          'modified',
          'moving',
          'resizing',
          'rotating',
          'scaling',
          'skewing',
          'changed',
          'modifyPoly',
          'modifyPath',
        ];

        test('should subscribe activeSelection that contains object', () {
          final manager = ActiveSelectionLayoutManager();
          final object = _SpyObject();
          Group([
            object
          ], {
            'interactive': true,
            'subTargetCheck': true,
          });
          final as = _SpyActiveSelection([object], {'layoutManager': manager});
          object.spying = true;
          as.spying = true;
          manager.subscribeTargets(RegistrationContext(
            targets: [object],
            target: as,
          ));
          expect(object.onCalls, 0);
          expect(object.offCalls, 0);
          expect(as.onCalls, triggers.length);
          expect(object.offCalls, 0);
        });

        test(
            'a subscribed activeSelection should trigger layout on the object parent once per parent',
            () {
          final transformTriggers =
              triggers.where((trigger) => trigger != 'changed').toList();
          final object = FabricObject();
          final object2 = FabricObject();
          final object3 = FabricObject();
          final object4 = FabricObject();
          final groupLM = _SpyLayoutManager();
          final group = Group([
            object,
            object2
          ], {
            'interactive': true,
            'subTargetCheck': true,
            'layoutManager': groupLM,
          });
          final group2LM = _SpyLayoutManager();
          final group2 = Group([
            object3,
            object4
          ], {
            'interactive': true,
            'subTargetCheck': true,
            'layoutManager': group2LM,
          });
          final asLM = _SpyActiveSelectionLayoutManager();
          final as = ActiveSelection(
              [object, object2, object3, object4], {'layoutManager': asLM});
          final asPerformLayout = asLM.calls;
          final groupPerformLayout = groupLM.calls;
          final groupPerformLayout2 = group2LM.calls;
          groupPerformLayout.clear();
          groupPerformLayout2.clear();
          asPerformLayout.clear();
          // group have registered the AS
          expect(group.layoutManager.$subscriptions[as], isNotNull);
          expect(group2.layoutManager.$subscriptions[as], isNotNull);
          // the AS has registered nothing
          expect(as.layoutManager.$subscriptions.length, 0);

          final event = createLayoutEvent(as);
          for (final trigger in transformTriggers) {
            as.fire(trigger, event);
          }
          // the as does not need to perform a layout and indeed is not called
          expect(asPerformLayout, isEmpty);
          _expectCalls(groupPerformLayout, event, group, transformTriggers);
          _expectCalls(groupPerformLayout2, event, group2, transformTriggers);
          expect(groupPerformLayout.length, transformTriggers.length);
          expect(groupPerformLayout2.length, transformTriggers.length);
          // we remove a single object, but both group and group2 have multiple object in the as
          // so with this removal nothing changes.
          as.remove([object]);
          groupPerformLayout.clear();
          groupPerformLayout2.clear();
          asPerformLayout.clear();

          for (final trigger in transformTriggers) {
            as.fire(trigger, event);
          }
          expect(asPerformLayout, isEmpty);
          _expectCalls(groupPerformLayout, event, group, transformTriggers);
          _expectCalls(groupPerformLayout2, event, group2, transformTriggers);
          expect(groupPerformLayout.length, transformTriggers.length);
          expect(groupPerformLayout2.length, transformTriggers.length);

          groupPerformLayout.clear();
          groupPerformLayout2.clear();
          asPerformLayout.clear();
          // now that we deselect object 2, the first group is out from the AS
          as.remove([object2]);
          expect(group.layoutManager.$subscriptions[as], isNull);
          expect(group2.layoutManager.$subscriptions[as], isNotNull);
          // now the active selection is empty and none of the groups is affected by the AS events
          as.removeAll();
          expect(group2.layoutManager.$subscriptions[as], isNull);

          groupPerformLayout.clear();
          groupPerformLayout2.clear();
          asPerformLayout.clear();

          for (final trigger in transformTriggers) {
            as.fire(trigger, event);
          }
          expect(groupPerformLayout, isEmpty);
          expect(groupPerformLayout2, isEmpty);
          expect(asPerformLayout, isEmpty);
        });
      });
    });
  });
}
