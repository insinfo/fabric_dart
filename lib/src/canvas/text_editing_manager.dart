// Port of fabric.js `src/canvas/TextEditingManager.ts`.

import 'dart:js_interop';

import 'package:web/web.dart' as web;

import '../event_type_defs.dart';
import '../observable.dart' show VoidFunction;
import '../shapes/i_text/i_text_behavior.dart';
import '../util/internals/remove_from_array.dart';
import 'canvas.dart';

/// In charge of synchronizing all interactive text instances of a canvas
class TextEditingManager {
  List<ITextBehavior> _targets = <ITextBehavior>[];
  ITextBehavior? _target;
  VoidFunction? _$$disposer;

  /// TS `private targets` (read access for tests/inspection).
  List<ITextBehavior> get targets => _targets;

  /// TS `private target` (read access for tests/inspection).
  ITextBehavior? get target => _target;

  TextEditingManager(Canvas canvas) {
    final JSFunction cb = ((web.Event _) {
      final activeObject = canvas.getActiveObject();
      final hiddenTextarea =
          activeObject is ITextBehavior ? activeObject.hiddenTextarea : null;
      hiddenTextarea?.focus();
    }).toJS;
    final el = canvas.upperCanvasEl;
    el.addEventListener('click', cb);
    _$$disposer = () => el.removeEventListener('click', cb);
  }

  void exitTextEditing() {
    _target = null;
    for (final target in List<ITextBehavior>.of(_targets)) {
      if (target.isEditing) {
        target.exitEditing();
      }
    }
  }

  void add(ITextBehavior target) {
    _targets.add(target);
  }

  void remove(ITextBehavior target) {
    unregister(target);
    removeFromArray(_targets, target);
  }

  void register(ITextBehavior target) {
    _target = target;
  }

  void unregister(ITextBehavior target) {
    if (identical(target, _target)) {
      _target = null;
    }
  }

  void onMouseMove(TPointerEvent e) {
    final target = _target;
    if (target != null && target.isEditing) {
      target.updateSelectionOnMouseMove(e);
    }
  }

  void clear() {
    _targets = <ITextBehavior>[];
    _target = null;
  }

  void dispose() {
    clear();
    _$$disposer?.call();
    _$$disposer = null;
  }
}
