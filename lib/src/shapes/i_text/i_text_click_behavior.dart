// Port of fabric.js `src/shapes/IText/ITextClickBehavior.ts`.

import 'dart:js_interop';
import 'dart:math' as math;

import 'package:web/web.dart' as web;

import '../../canvas/canvas.dart';
import '../../event_type_defs.dart';
import '../../observable.dart';
import '../../point.dart';
import '../../util/misc/matrix.dart';
import 'draggable_text_delegate.dart';
import 'i_text.dart';
import 'i_text_key_behavior.dart';

/// `LEFT_CLICK === 0`
bool _notALeftClick(web.Event e) =>
    e.isA<web.MouseEvent>() && (e as web.MouseEvent).button != 0;

abstract class ITextClickBehavior extends ITextKeyBehavior {
  ITextClickBehavior(super.text, [super.options]);

  late DraggableTextDelegate draggableTextDelegate;

  @override
  void initBehavior() {
    // Initializes event handlers related to cursor or selection
    on('mousedown', $mouseDownHandler);
    on('mouseup', mouseUpHandler);
    on('mousedblclick', doubleClickHandler);
    on('mousetripleclick', tripleClickHandler);

    draggableTextDelegate = DraggableTextDelegate(this as IText);

    super.initBehavior();
  }

  /// If this method returns true a mouse move operation over a text selection
  /// will not prevent the native mouse event allowing the browser to start a drag operation.
  /// shouldStartDragging can be read 'do not prevent default for mouse move event'
  /// To prevent drag and drop between objects both shouldStartDragging and onDragStart should return false
  /// @returns
  @override
  bool shouldStartDragging([TPointerEvent? e]) {
    return draggableTextDelegate.isActive();
  }

  /// @public override this method to control whether instance should/shouldn't become a drag source,
  /// @see also {@link DraggableTextDelegate#isActive}
  /// To prevent drag and drop between objects both shouldStartDragging and onDragStart should return false
  /// @returns {boolean} should handle event
  @override
  bool onDragStart(web.DragEvent e) {
    return draggableTextDelegate.onDragStart(e);
  }

  /// @public override this method to control whether instance should/shouldn't become a drop target
  @override
  bool canDrop(web.DragEvent e) {
    return draggableTextDelegate.canDrop(e);
  }

  /// Default handler for double click, select a word
  void doubleClickHandler(FabricEvent options) {
    if (!isEditing) {
      return;
    }
    selectWord(getSelectionStartFromPointer(options.e as web.Event));
    renderCursorOrSelection();
  }

  /// Default handler for triple click, select a line
  void tripleClickHandler(FabricEvent options) {
    if (!isEditing) {
      return;
    }
    selectLine(getSelectionStartFromPointer(options.e as web.Event));
    renderCursorOrSelection();
  }

  /// Default event handler for the basic functionalities needed on _mouseDown
  /// can be overridden to do something different.
  /// Scope of this implementation is: find the click position, set selectionStart
  /// find selectionEnd, initialize the drawing of either cursor or selection area
  /// initializing a mousedDown on a text area will cancel fabricjs knowledge of
  /// current compositionMode. It will be set to false.
  void $mouseDownHandler(FabricEvent options) {
    final e = options.e as web.Event;
    final alreadySelected = options['alreadySelected'] == true;
    if (canvas == null ||
        !editable ||
        _notALeftClick(e) ||
        getActiveControl() != null) {
      return;
    }

    if (draggableTextDelegate.start(e)) {
      return;
    }

    (canvas as Canvas).textEditingManager.register(this);

    if (alreadySelected) {
      inCompositionMode = false;
      setCursorByClick(e);
    }

    if (isEditing) {
      $$selectionStartOnMouseDown = selectionStart;
      if (selectionStart == selectionEnd) {
        abortCursorAnimation();
      }
      renderCursorOrSelection();
    }
    selected = selected || alreadySelected || isEditing;
  }

  /// standard handler for mouse up, overridable
  /// @private
  void mouseUpHandler(FabricEvent options) {
    final e = options.e as web.Event;
    final transform = options.transform as Transform?;
    final didDrag = draggableTextDelegate.end(e);

    final canvas = this.canvas;
    if (canvas != null) {
      (canvas as Canvas).textEditingManager.unregister(this);

      final activeObject = canvas.$activeObject;
      if (activeObject != null && !identical(activeObject, this)) {
        // avoid running this logic when there is an active object
        // this because is possible with shift click and fast clicks,
        // to rapidly deselect and reselect this object and trigger an enterEdit
        return;
      }
    }

    if (!editable ||
        (group != null && !group!.interactive) ||
        (transform != null && transform.actionPerformed) ||
        _notALeftClick(e) ||
        didDrag) {
      return;
    }

    if (selected && getActiveControl() == null) {
      enterEditing(e);
      if (selectionStart == selectionEnd) {
        initDelayedCursor(true);
      } else {
        renderCursorOrSelection();
      }
    }
  }

  /// Changes cursor location in a text depending on passed pointer (x/y) object
  /// @param {TPointerEvent} e Event object
  void setCursorByClick(TPointerEvent e) {
    final newSelection = getSelectionStartFromPointer(e),
        start = selectionStart,
        end = selectionEnd;
    if (_shiftKey(e)) {
      setSelectionStartEndWithShift(start, end, newSelection);
    } else {
      selectionStart = newSelection;
      selectionEnd = newSelection;
    }
    if (isEditing) {
      $fireSelectionChanged();
      $updateTextarea();
    }
  }

  static bool _shiftKey(web.Event e) {
    if (e.isA<web.MouseEvent>()) return (e as web.MouseEvent).shiftKey;
    if (e.isA<web.TouchEvent>()) return (e as web.TouchEvent).shiftKey;
    if (e.isA<web.KeyboardEvent>()) return (e as web.KeyboardEvent).shiftKey;
    return false;
  }

  /// Returns index of a character corresponding to where an object was clicked
  /// @param {TPointerEvent} e Event object
  /// @return {Number} Index of a character
  @override
  int getSelectionStartFromPointer(TPointerEvent e) {
    final mouseOffset = (canvas! as Canvas)
        .getScenePoint(e)
        .transform(invertTransform(calcTransformMatrix()))
        .add(Point(-$getLeftOffset(), -$getTopOffset()));
    double height = 0;
    var charIndex = 0, lineIndex = 0;

    for (var i = 0; i < $textLines.length; i++) {
      if (height <= mouseOffset.y) {
        height += getHeightOfLine(i);
        lineIndex = i;
        if (i > 0) {
          charIndex +=
              $textLines[i - 1].length + missingNewlineOffset(i - 1);
        }
      } else {
        break;
      }
    }
    final charLength = $textLines[lineIndex].length;
    // _getLineLeftOffset must be called before reading __charBounds — it lazily populates them via _measureLine
    final lineLeftOffset = $getLineLeftOffset(lineIndex);
    final chars = $$charBounds[lineIndex]!;
    final isRtl = direction == 'rtl';
    final effectiveX = isRtl ? lineLeftOffset - mouseOffset.x : mouseOffset.x;
    var width = isRtl ? 0.0 : lineLeftOffset.abs();
    for (var j = 0; j < charLength; j++) {
      final charWidth = chars[j].kernedWidth;
      final widthAfter = width + charWidth;
      if (effectiveX <= widthAfter) {
        if ((effectiveX - widthAfter).abs() <= (effectiveX - width).abs()) {
          charIndex++;
        }
        break;
      }
      width = widthAfter;
      charIndex++;
    }

    return math.min(
      // if object is horizontally flipped, mirror cursor location from the end
      flipX ? charLength - charIndex : charIndex,
      $text.length,
    );
  }
}
