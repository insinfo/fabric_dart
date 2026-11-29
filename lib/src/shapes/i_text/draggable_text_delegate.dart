// Port of fabric.js `src/shapes/IText/DraggableTextDelegate.ts`.

import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:math' as math;

import 'package:web/web.dart' as web;

import '../../canvas/canvas.dart';
import '../../constants.dart';
import '../../event_type_defs.dart';
import '../../observable.dart';
import '../../point.dart';
import '../../util/dom_misc.dart';
import '../../util/internals/clone_styles.dart';
import '../../util/internals/dom_style.dart';
import '../object/object.dart';
import '../text/styled_text.dart';
import 'i_text.dart';

/// #### Dragging IText/Textbox Lifecycle
/// - {@link start} is called from `mousedown` {@link IText#_mouseDownHandler} and determines if dragging should start by testing {@link isPointerOverSelection}
/// - if true `mousedown` {@link IText#_mouseDownHandler} is blocked to keep selection
/// - if the pointer moves, canvas fires numerous mousemove {@link Canvas#_onMouseMove} that we make sure **aren't** prevented ({@link IText#shouldStartDragging}) in order for the window to start a drag session
/// - once/if the session starts canvas calls {@link onDragStart} on the active object to determine if dragging should occur
/// - canvas fires relevant drag events that are handled by the handlers defined in this scope
/// - {@link end} is called from `mouseup` {@link IText#mouseUpHandler}, blocking IText default click behavior
/// - in case the drag session didn't occur, {@link end} handles a click, since logic to do so was blocked during `mousedown`
class DraggableTextDelegate {
  final IText target;
  bool _$$mouseDownInPlace = false;
  bool _$$dragStartFired = false;
  bool _$$isDraggingOver = false;
  TextSelection? _$$dragStartSelection;
  VoidFunction? _$$dragImageDisposer;
  void Function()? _dispose;

  DraggableTextDelegate(this.target) {
    final disposers = <VoidFunction>[
      target.on('dragenter', dragEnterHandler),
      target.on('dragover', dragOverHandler),
      target.on('dragleave', (_) => dragLeaveHandler()),
      target.on('dragend', dragEndHandler),
      target.on('drop', dropHandler),
    ];
    _dispose = () {
      for (final d in disposers) {
        d();
      }
      _dispose = null;
    };
  }

  bool isPointerOverSelection(TPointerEvent e) {
    final target = this.target;
    final newSelection = target.getSelectionStartFromPointer(e);
    return target.isEditing &&
        newSelection >= target.selectionStart &&
        newSelection <= target.selectionEnd &&
        target.selectionStart < target.selectionEnd;
  }

  /// @public override this method to disable dragging and default to mousedown logic
  bool start(TPointerEvent e) {
    return _$$mouseDownInPlace = isPointerOverSelection(e);
  }

  /// @public override this method to disable dragging without discarding selection
  bool isActive() {
    return _$$mouseDownInPlace;
  }

  /// Ends interaction and sets cursor in case of a click
  /// @returns true if was active
  bool end(TPointerEvent e) {
    final active = isActive();
    if (active && !_$$dragStartFired) {
      // mousedown has been blocked since `active` is true => cursor has not been set.
      // `__dragStartFired` is false => dragging didn't occur, pointer didn't move and is over selection.
      // meaning this is actually a click, `active` is a false positive.
      target.setCursorByClick(e);
      target.initDelayedCursor(true);
    }
    _$$mouseDownInPlace = false;
    _$$dragStartFired = false;
    _$$isDraggingOver = false;
    return active;
  }

  TextSelection? getDragStartSelection() {
    return _$$dragStartSelection;
  }

  /// Override to customize the drag image
  /// https://developer.mozilla.org/en-US/docs/Web/API/DataTransfer/setDragImage
  void setDragImage(web.DragEvent e, TextSelection selection) {
    final selectionStart = selection.selectionStart,
        selectionEnd = selection.selectionEnd;
    final target = this.target;
    final canvas = target.canvas! as Canvas;
    final flipFactor = Point(target.flipX ? -1 : 1, target.flipY ? -1 : 1);
    final boundaries = target.$getCursorBoundaries(selectionStart);
    final selectionPosition = Point(
      boundaries.left + boundaries.leftOffset,
      boundaries.top + boundaries.topOffset,
    ).multiply(flipFactor);
    final pos = selectionPosition.transform(target.calcTransformMatrix());
    final pointer = canvas.getScenePoint(e);
    final diff = pointer.subtract(pos);
    final retinaScaling = target.getCanvasRetinaScaling();
    final bbox = target.getBoundingRect();
    final correction = pos.subtract(Point(bbox.left, bbox.top));
    final vpt = canvas.viewportTransform;
    final offset = correction.add(diff).transform(vpt, true);
    //  prepare instance for drag image snapshot by making all non selected text invisible
    final bgc = target.backgroundColor;
    final styles = cloneStyles(target.styles);
    target.backgroundColor = '';
    final styleOverride = <String, dynamic>{
      'stroke': 'transparent',
      'fill': 'transparent',
      'textBackgroundColor': 'transparent',
    };
    target.setSelectionStyles(styleOverride, 0, selectionStart);
    target.setSelectionStyles(styleOverride, selectionEnd, target.text.length);
    target.dirty = true;
    final dragImage = target.toCanvasElement(ObjectToCanvasElementOptions(
      enableRetinaScaling: canvas.enableRetinaScaling,
      viewportTransform: true,
    ));
    // restore values
    target.backgroundColor = bgc;
    target.styles = styles;
    target.dirty = true;
    //  position drag image offscreen
    setStyle(dragImage, <String, String>{
      'position': 'fixed',
      'left': '${-dragImage.width}px',
      'border': NONE,
      'width': '${_jsNum(dragImage.width / retinaScaling)}px',
      'height': '${_jsNum(dragImage.height / retinaScaling)}px',
    });
    _$$dragImageDisposer?.call();
    _$$dragImageDisposer = () {
      dragImage.remove();
    };
    final web.EventTarget? eventTarget = e.target;
    final web.Element element =
        (eventTarget != null && eventTarget.isA<web.Element>())
            ? eventTarget as web.Element
            : target.hiddenTextarea!;
    getDocumentFromElement(element)!.body!.appendChild(dragImage);
    // PORT NOTE: package:web types the offset as `int`; TS passes the
    // fractional offset (the browser converts it), so call it untyped.
    (e.dataTransfer as JSObject?)?.callMethod<JSAny?>(
        'setDragImage'.toJS, dragImage, offset.x.toJS, offset.y.toJS);
  }

  /// @returns {boolean} determines whether {@link target} should/shouldn't become a drag source
  bool onDragStart(web.DragEvent e) {
    _$$dragStartFired = true;
    final target = this.target;
    final active = isActive();
    final dataTransfer = e.dataTransfer;
    if (active && dataTransfer != null) {
      final TextSelection selection = _$$dragStartSelection = (
        selectionStart: target.selectionStart,
        selectionEnd: target.selectionEnd,
      );
      final value = target.$text
          .sublist(selection.selectionStart, selection.selectionEnd)
          .join('');
      dataTransfer.setData('text/plain', value);
      dataTransfer.setData(
        'application/fabric',
        jsonEncode(<String, dynamic>{
          'value': value,
          'styles': target.getSelectionStyles(
            selection.selectionStart,
            selection.selectionEnd,
            true,
          ),
        }),
      );
      dataTransfer.effectAllowed = 'copyMove';
      setDragImage(e, selection);
    }
    target.abortCursorAnimation();
    return active;
  }

  /// use {@link targetCanDrop} to respect overriding
  /// @returns {boolean} determines whether {@link target} should/shouldn't become a drop target
  bool canDrop(web.DragEvent e) {
    if (target.editable &&
        target.getActiveControl() == null &&
        // read dynamically: a partial event may lack it (JS `undefined`)
        (e as JSObject)
                .getProperty<JSAny?>('defaultPrevented'.toJS)
                .dartify() !=
            true) {
      if (isActive() && _$$dragStartSelection != null) {
        //  drag source trying to drop over itself
        //  allow dropping only outside of drag start selection
        final index = target.getSelectionStartFromPointer(e);
        final dragStartSelection = _$$dragStartSelection!;
        return index < dragStartSelection.selectionStart ||
            index > dragStartSelection.selectionEnd;
      }
      return true;
    }
    return false;
  }

  /// in order to respect overriding {@link IText#canDrop} we call that instead of calling {@link canDrop} directly
  bool targetCanDrop(web.DragEvent e) {
    return target.canDrop(e);
  }

  void dragEnterHandler(FabricEvent ev) {
    final e = ev.e as web.DragEvent;
    final canDrop = targetCanDrop(e);
    if (!_$$isDraggingOver && canDrop) {
      _$$isDraggingOver = true;
    }
  }

  void dragOverHandler(FabricEvent ev) {
    final e = ev.e as web.DragEvent;
    final canDrop = targetCanDrop(e);
    if (!_$$isDraggingOver && canDrop) {
      _$$isDraggingOver = true;
    } else if (_$$isDraggingOver && !canDrop) {
      //  drop state has changed
      _$$isDraggingOver = false;
    }
    if (_$$isDraggingOver) {
      //  can be dropped, inform browser
      e.preventDefault();
      //  inform event subscribers
      ev['canDrop'] = true;
      ev['dropTarget'] = target;
    }
  }

  void dragLeaveHandler() {
    if (_$$isDraggingOver || isActive()) {
      _$$isDraggingOver = false;
    }
  }

  /// Override the `text/plain | application/fabric` types of {@link DragEvent#dataTransfer}
  /// in order to change the drop value or to customize styling respectively, by listening to the `drop:before` event
  /// https://developer.mozilla.org/en-US/docs/Web/API/HTML_Drag_and_Drop_API/Drag_operations#performing_a_drop
  void dropHandler(FabricEvent ev) {
    final e = ev.e as web.DragEvent;
    final didDrop = e.defaultPrevented;
    _$$isDraggingOver = false;
    // inform browser that the drop has been accepted
    e.preventDefault();
    var insert = e.dataTransfer?.getData('text/plain');
    if (insert != null && insert.isNotEmpty && !didDrop) {
      final target = this.target;
      final canvas = target.canvas! as Canvas;
      var insertAt = target.getSelectionStartFromPointer(e);
      final types = e.dataTransfer!.types.toDart.map((t) => t.toDart);
      List<TextStyleDeclaration?>? styles;
      if (types.contains('application/fabric')) {
        final parsed =
            jsonDecode(e.dataTransfer!.getData('application/fabric'));
        final rawStyles = parsed is Map ? parsed['styles'] : null;
        if (rawStyles is List) {
          styles = rawStyles
              .map((s) => s is Map ? Map<String, dynamic>.from(s) : null)
              .toList();
        }
      }
      final trailing = insert[math.max(0, insert.length - 1)];
      const selectionStartOffset = 0;
      //  drag and drop in same instance
      if (_$$dragStartSelection != null) {
        final selectionStart = _$$dragStartSelection!.selectionStart;
        final selectionEnd = _$$dragStartSelection!.selectionEnd;
        if (insertAt > selectionStart && insertAt <= selectionEnd) {
          insertAt = selectionStart;
        } else if (insertAt > selectionEnd) {
          insertAt -= selectionEnd - selectionStart;
        }
        target.removeChars(selectionStart, selectionEnd);
        // prevent `dragend` from handling event
        _$$dragStartSelection = null;
      }
      //  remove redundant line break
      if (target.$reNewline.hasMatch(trailing) &&
          ((insertAt < target.$text.length &&
                  target.$reNewline.hasMatch(target.$text[insertAt])) ||
              insertAt == target.$text.length)) {
        insert = insert.trimRight();
      }
      //  inform subscribers
      ev['didDrop'] = true;
      ev['dropTarget'] = target;
      //  finalize
      target.insertChars(insert, styles, insertAt);
      // can this part be moved in an outside event? andrea to check.
      canvas.setActiveObject(target);
      target.enterEditing(e);
      target.selectionStart = math.min(
        insertAt + selectionStartOffset,
        target.$text.length,
      );
      target.selectionEnd = math.min(
        target.selectionStart + insert.length,
        target.$text.length,
      );
      target.$updateTextarea();
      target.hiddenTextarea!.focus();
      target.fire(CHANGED, <String, dynamic>{
        'index': insertAt + selectionStartOffset,
        'action': 'drop',
      });
      canvas.fire('text:changed', <String, dynamic>{'target': target});
      canvas.contextTopDirty = true;
      canvas.requestRenderAll();
    }
  }

  /// fired only on the drag source after drop (if occurred)
  /// handle changes to the drag source in case of a drop on another object or a cancellation
  /// https://developer.mozilla.org/en-US/docs/Web/API/HTML_Drag_and_Drop_API/Drag_operations#finishing_a_drag
  void dragEndHandler(FabricEvent ev) {
    final e = ev.e as web.DragEvent;
    if (isActive() && _$$dragStartFired) {
      //  once the drop event finishes we check if we need to change the drag source
      //  if the drag source received the drop we bail out since the drop handler has already handled logic
      if (_$$dragStartSelection != null) {
        final target = this.target;
        final canvas = this.target.canvas!;
        final selectionStart = _$$dragStartSelection!.selectionStart;
        final selectionEnd = _$$dragStartSelection!.selectionEnd;
        final dropEffect = e.dataTransfer?.dropEffect;
        final effect =
            (dropEffect == null || dropEffect.isEmpty) ? NONE : dropEffect;
        if (effect == NONE) {
          // pointer is back over selection
          target.selectionStart = selectionStart;
          target.selectionEnd = selectionEnd;
          target.$updateTextarea();
          target.hiddenTextarea!.focus();
        } else {
          target.clearContextTop();
          if (effect == 'move') {
            target.removeChars(selectionStart, selectionEnd);
            target.selectionStart = target.selectionEnd = selectionStart;
            target.$updateTextarea();
            target.fire(CHANGED, <String, dynamic>{
              'index': selectionStart,
              'action': 'dragend',
            });
            canvas.fire('text:changed', <String, dynamic>{'target': target});
            canvas.requestRenderAll();
          }
          target.exitEditing();
        }
      }
    }

    _$$dragImageDisposer?.call();
    _$$dragImageDisposer = null;
    _$$dragStartSelection = null;
    _$$isDraggingOver = false;
  }

  void dispose() {
    _dispose?.call();
  }
}

String _jsNum(double v) {
  if (v == v.truncateToDouble() && v.abs() < 1e21) {
    return v.toInt().toString();
  }
  return v.toString();
}
