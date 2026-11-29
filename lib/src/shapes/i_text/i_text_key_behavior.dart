// Port of fabric.js `src/shapes/IText/ITextKeyBehavior.ts`.

import 'dart:js_interop';
import 'dart:math' as math;

import 'package:web/web.dart' as web;

import '../../config.dart';
import '../../constants.dart';
import '../../env/index.dart';
import '../../util/dom_misc.dart';
import '../../util/misc/cap_value.dart';
import '../text/styled_text.dart';
import 'constants.dart';
import 'constants.dart' as itext_constants;
import 'i_text_behavior.dart';

abstract class ITextKeyBehavior extends ITextBehavior {
  ITextKeyBehavior(super.text, [super.options]);

  /// For functionalities on keyDown
  /// Map a special key to a function of the instance/prototype
  /// If you need different behavior for ESC or TAB or arrows, you have to change
  /// this map setting the name of a function that you build on the IText or
  /// your prototype.
  /// the map change will affect all Instances unless you need for only some text Instances
  /// in that case you have to clone this object and assign your Instance.
  /// this.keysMap = Object.assign({}, this.keysMap);
  /// The function must be in IText.prototype.myFunction And will receive event as args[0]
  ///
  /// PORT NOTE: names are resolved by [callKeyMapMethod]. Custom names can be
  /// provided as functions `void Function(web.KeyboardEvent)` stored with
  /// `set(name, fn)` (extra properties).
  TKeyMapIText keysMap = itext_constants.keysMap;

  TKeyMapIText keysMapRtl = itext_constants.keysMapRtl;

  /// For functionalities on keyUp + ctrl || cmd
  TKeyMapIText ctrlKeysMapUp = itext_constants.ctrlKeysMapUp;

  /// For functionalities on keyDown + ctrl || cmd
  TKeyMapIText ctrlKeysMapDown = itext_constants.ctrlKeysMapDown;

  /// DOM container to append the hiddenTextarea.
  /// An alternative to attaching to the document.body.
  /// Useful to reduce laggish redraw of the full document.body tree and
  /// also with modals event capturing that won't let the textarea take focus.
  /// @type HTMLElement
  web.HTMLElement? hiddenTextareaContainer;

  // ignore: unused_field
  bool _clickHandlerInitialized = false;
  bool _copyDone = false;
  bool _fromPaste = false;

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'keysMap':
        return keysMap;
      case 'keysMapRtl':
        return keysMapRtl;
      case 'ctrlKeysMapUp':
        return ctrlKeysMapUp;
      case 'ctrlKeysMapDown':
        return ctrlKeysMapDown;
      case 'hiddenTextareaContainer':
        return hiddenTextareaContainer;
      case '_clickHandlerInitialized':
        return _clickHandlerInitialized;
      case '_copyDone':
        return _copyDone;
      case 'fromPaste':
        return _fromPaste;
      default:
        return super.getProperty(key);
    }
  }

  static TKeyMapIText _toKeyMap(Object? value) {
    if (value is TKeyMapIText) return value;
    final result = <int, String>{};
    if (value is Map) {
      value.forEach((k, v) {
        final key = k is int ? k : int.tryParse('$k');
        if (key != null && v != null) result[key] = '$v';
      });
    }
    return result;
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'keysMap':
        keysMap = _toKeyMap(value);
        break;
      case 'keysMapRtl':
        keysMapRtl = _toKeyMap(value);
        break;
      case 'ctrlKeysMapUp':
        ctrlKeysMapUp = _toKeyMap(value);
        break;
      case 'ctrlKeysMapDown':
        ctrlKeysMapDown = _toKeyMap(value);
        break;
      case 'hiddenTextareaContainer':
        hiddenTextareaContainer = value as web.HTMLElement?;
        break;
      case '_clickHandlerInitialized':
        _clickHandlerInitialized = identical(value, true);
        break;
      case '_copyDone':
        _copyDone = identical(value, true);
        break;
      case 'fromPaste':
        _fromPaste = identical(value, true);
        break;
      default:
        super.setProperty(key, value);
    }
  }

  /// Dart-only: resolves a key map entry (TS `this[keyMap[e.keyCode]](e)`).
  /// Override to add custom handlers, or store a
  /// `void Function(web.KeyboardEvent)` with `set(name, fn)`.
  void callKeyMapMethod(String name, web.KeyboardEvent e) {
    switch (name) {
      case 'moveCursorUp':
        moveCursorUp(e);
        break;
      case 'moveCursorDown':
        moveCursorDown(e);
        break;
      case 'moveCursorLeft':
        moveCursorLeft(e);
        break;
      case 'moveCursorRight':
        moveCursorRight(e);
        break;
      case 'exitEditing':
        exitEditing();
        break;
      case 'copy':
        copy();
        break;
      case 'paste':
        paste();
        break;
      case 'cmdAll':
        cmdAll();
        break;
      case 'selectAll':
        selectAll();
        break;
      case 'blur':
        blur();
        break;
      default:
        final custom = getProperty(name);
        if (custom is Function) {
          Function.apply(custom, <Object?>[e]);
        } else {
          // PORT NOTE: TS would throw `this[name] is not a function`.
          throw StateError('IText: no key handler method named "$name"');
        }
    }
  }

  // JS listeners kept as references (guide §7).
  late final JSFunction _onBlurJs = ((web.Event _) => blur()).toJS;
  late final JSFunction _onKeyDownJs =
      ((web.KeyboardEvent e) => onKeyDown(e)).toJS;
  late final JSFunction _onKeyUpJs = ((web.KeyboardEvent e) => onKeyUp(e)).toJS;
  late final JSFunction _onInputJs = ((web.Event e) => onInput(e)).toJS;
  late final JSFunction _onCopyJs = ((web.Event _) => copy()).toJS;
  late final JSFunction _onPasteJs = ((web.Event _) => paste()).toJS;
  late final JSFunction _onCompositionStartJs =
      ((web.Event _) => onCompositionStart()).toJS;
  late final JSFunction _onCompositionUpdateJs =
      ((web.CompositionEvent e) => onCompositionUpdate(e)).toJS;
  late final JSFunction _onCompositionEndJs =
      ((web.Event _) => onCompositionEnd()).toJS;

  /// Initializes hidden textarea (needed to bring up keyboard in iOS)
  @override
  void initHiddenTextarea() {
    final doc = (canvas != null
            ? getDocumentFromElement(canvas!.getElement())
            : null) ??
        getFabricDocument();
    final textarea = doc.createElement('textarea') as web.HTMLTextAreaElement;
    <String, String>{
      'autocapitalize': 'off',
      'autocorrect': 'off',
      'autocomplete': 'off',
      'spellcheck': 'false',
      'data-fabric': 'textarea',
      'wrap': 'off',
      'name': 'fabricTextarea',
    }.forEach((attribute, value) => textarea.setAttribute(attribute, value));
    final position = $calcTextareaPosition();
    // line-height: 1px; was removed from the style to fix this:
    // https://bugs.chromium.org/p/chromium/issues/detail?id=870966
    textarea.style.cssText =
        'position: absolute; top: ${position.top}; left: ${position.left}; z-index: -999; opacity: 0; width: 1px; height: 1px; font-size: 1px; padding-top: ${position.fontSize ?? 'undefined'};';

    (hiddenTextareaContainer ?? doc.body!).appendChild(textarea);

    <String, JSFunction>{
      'blur': _onBlurJs,
      'keydown': _onKeyDownJs,
      'keyup': _onKeyUpJs,
      'input': _onInputJs,
      'copy': _onCopyJs,
      'cut': _onCopyJs,
      'paste': _onPasteJs,
      'compositionstart': _onCompositionStartJs,
      'compositionupdate': _onCompositionUpdateJs,
      'compositionend': _onCompositionEndJs,
    }.forEach(
        (eventName, handler) => textarea.addEventListener(eventName, handler));
    hiddenTextarea = textarea;
  }

  /// Override this method to customize cursor behavior on textbox blur
  void blur() {
    abortCursorAnimation();
  }

  /// Handles keydown event
  /// only used for arrows and combination of modifier keys.
  /// @param {KeyboardEvent} e Event object
  void onKeyDown(web.KeyboardEvent e) {
    if (!isEditing) {
      return;
    }
    final keyMap = direction == 'rtl' ? keysMapRtl : keysMap;
    if (keyMap.containsKey(e.keyCode)) {
      callKeyMapMethod(keyMap[e.keyCode]!, e);
    } else if (ctrlKeysMapDown.containsKey(e.keyCode) &&
        (e.ctrlKey || e.metaKey)) {
      callKeyMapMethod(ctrlKeysMapDown[e.keyCode]!, e);
    } else {
      return;
    }
    e.stopImmediatePropagation();
    e.preventDefault();
    if (e.keyCode >= 33 && e.keyCode <= 40) {
      // if i press an arrow key just update selection
      inCompositionMode = false;
      clearContextTop();
      renderCursorOrSelection();
    } else {
      canvas?.requestRenderAll();
    }
  }

  /// Handles keyup event
  /// We handle KeyUp because ie11 and edge have difficulties copy/pasting
  /// if a copy/cut event fired, keyup is dismissed
  /// @param {KeyboardEvent} e Event object
  void onKeyUp(web.KeyboardEvent e) {
    if (!isEditing || _copyDone || inCompositionMode) {
      _copyDone = false;
      return;
    }
    if (ctrlKeysMapUp.containsKey(e.keyCode) && (e.ctrlKey || e.metaKey)) {
      callKeyMapMethod(ctrlKeysMapUp[e.keyCode]!, e);
    } else {
      return;
    }
    e.stopImmediatePropagation();
    e.preventDefault();
    canvas?.requestRenderAll();
  }

  /// Handles onInput event
  /// @param {Event} e Event object
  void onInput([web.Event? e]) {
    final fromPaste = _fromPaste;
    final hiddenTextarea = this.hiddenTextarea!;
    final value = hiddenTextarea.value,
        selectionStart = hiddenTextarea.selectionStart,
        selectionEnd = hiddenTextarea.selectionEnd;
    _fromPaste = false;
    e?.stopPropagation();
    if (!isEditing) {
      return;
    }
    void updateAndFire() {
      updateFromTextArea();
      fire(CHANGED);
      final canvas = this.canvas;
      if (canvas != null) {
        canvas.fire('text:changed', <String, dynamic>{'target': this});
        canvas.requestRenderAll();
      }
    }

    if (hiddenTextarea.value == '') {
      styles = <int, Map<int, TextStyleDeclaration>>{};
      updateAndFire();
      return;
    }
    // decisions about style changes.
    final nextText = $splitTextIntoLines(value).graphemeText,
        charCount = $text.length,
        nextCharCount = nextText.length,
        selectionStart0 = this.selectionStart,
        selectionEnd0 = this.selectionEnd,
        selection = selectionStart0 != selectionEnd0;
    List<TextStyleDeclaration?>? copiedStyle;
    List<String>? removedText;
    var charDiff = nextCharCount - charCount;
    int removeFrom, removeTo;

    final textareaSelection = fromStringToGraphemeSelection(
      selectionStart,
      selectionEnd,
      value,
    );
    final backDelete = selectionStart0 > textareaSelection.selectionStart;

    if (selection) {
      removedText = _slice($text, selectionStart0, selectionEnd0);
      charDiff += selectionEnd0 - selectionStart0;
    } else if (nextCharCount < charCount) {
      if (backDelete) {
        removedText = _slice($text, selectionEnd0 + charDiff, selectionEnd0);
      } else {
        removedText =
            _slice($text, selectionStart0, selectionStart0 - charDiff);
      }
    }
    final insertedText = _slice(
      nextText,
      textareaSelection.selectionEnd - charDiff,
      textareaSelection.selectionEnd,
    );
    if (removedText != null && removedText.isNotEmpty) {
      if (insertedText.isNotEmpty) {
        // let's copy some style before deleting.
        // we want to copy the style before the cursor OR the style at the cursor if selection
        // is bigger than 0.
        final firstStyles = getSelectionStyles(
          selectionStart0,
          selectionStart0 + 1,
          false,
        );
        // now duplicate the style one for each inserted text.
        copiedStyle = insertedText
            .map(
              (_) =>
                  // this return an array of references, but that is fine since we are
                  // copying the style later.
                  firstStyles.isNotEmpty ? firstStyles[0] : null,
            )
            .toList();
      }
      if (selection) {
        removeFrom = selectionStart0;
        removeTo = selectionEnd0;
      } else if (backDelete) {
        // detect differences between forwardDelete and backDelete
        removeFrom = selectionEnd0 - removedText.length;
        removeTo = selectionEnd0;
      } else {
        removeFrom = selectionEnd0;
        removeTo = selectionEnd0 + removedText.length;
      }
      removeStyleFromTo(removeFrom, removeTo);
    }
    if (insertedText.isNotEmpty) {
      final copyPasteData = getEnv().copyPasteData;
      if (fromPaste &&
          insertedText.join('') == copyPasteData.copiedText &&
          !config.disableStyleCopyPaste) {
        copiedStyle = copyPasteData.copiedTextStyle;
      }
      insertNewStyleBlock(insertedText, selectionStart0, copiedStyle);
    }
    updateAndFire();
  }

  /// Composition start
  void onCompositionStart() {
    inCompositionMode = true;
  }

  /// Composition end
  void onCompositionEnd() {
    inCompositionMode = false;
  }

  void onCompositionUpdate(web.CompositionEvent e) {
    final target = e.target as web.HTMLTextAreaElement;
    compositionStart = target.selectionStart;
    compositionEnd = target.selectionEnd;
    updateTextareaPosition();
  }

  /// Copies selected text
  void copy() {
    if (selectionStart == selectionEnd) {
      //do not cut-copy if no selection
      return;
    }
    final copyPasteData = getEnv().copyPasteData;
    copyPasteData.copiedText = getSelectedText();
    if (config.disableStyleCopyPaste) {
      copyPasteData.copiedTextStyle = null;
    } else {
      copyPasteData.copiedTextStyle = getSelectionStyles(
        selectionStart,
        selectionEnd,
        true,
      );
    }
    _copyDone = true;
  }

  /// Pastes text
  void paste() {
    _fromPaste = true;
  }

  /// Finds the width in pixels before the cursor on the same line
  /// @private
  /// @param {Number} lineIndex
  /// @param {Number} charIndex
  /// @return {Number} widthBeforeCursor width before cursor
  double $getWidthBeforeCursor(int lineIndex, int charIndex) {
    var widthBeforeCursor = $getLineLeftOffset(lineIndex);

    if (charIndex > 0) {
      final bound = $$charBounds[lineIndex]![charIndex - 1];
      widthBeforeCursor += bound.left + bound.width;
    }
    return widthBeforeCursor;
  }

  /// Gets start offset of a selection
  /// @param {KeyboardEvent} e Event object
  /// @param {Boolean} isRight
  /// @return {Number}
  int getDownCursorOffset(web.KeyboardEvent e, bool isRight) {
    final selectionProp = $getSelectionForOffset(e, isRight),
        cursorLocation = get2DCursorLocation(selectionProp),
        lineIndex = cursorLocation.lineIndex;
    // if on last line, down cursor goes to end of line
    if (lineIndex == $textLines.length - 1 || e.metaKey || e.keyCode == 34) {
      // move to the end of a text
      return $text.length - selectionProp;
    }
    final charIndex = cursorLocation.charIndex,
        widthBeforeCursor = $getWidthBeforeCursor(lineIndex, charIndex),
        indexOnOtherLine = $getIndexOnLine(lineIndex + 1, widthBeforeCursor),
        textAfterCursor = _slice($textLines[lineIndex], charIndex);
    return textAfterCursor.length +
        indexOnOtherLine +
        1 +
        missingNewlineOffset(lineIndex);
  }

  /// private
  /// Helps finding if the offset should be counted from Start or End
  /// @param {KeyboardEvent} e Event object
  /// @param {Boolean} isRight
  /// @return {Number}
  int $getSelectionForOffset(web.KeyboardEvent e, bool isRight) {
    if (e.shiftKey && selectionStart != selectionEnd && isRight) {
      return selectionEnd;
    } else {
      return selectionStart;
    }
  }

  /// @param {KeyboardEvent} e Event object
  /// @param {Boolean} isRight
  /// @return {Number}
  int getUpCursorOffset(web.KeyboardEvent e, bool isRight) {
    final selectionProp = $getSelectionForOffset(e, isRight),
        cursorLocation = get2DCursorLocation(selectionProp),
        lineIndex = cursorLocation.lineIndex;
    if (lineIndex == 0 || e.metaKey || e.keyCode == 33) {
      // if on first line, up cursor goes to start of line
      return -selectionProp;
    }
    final charIndex = cursorLocation.charIndex,
        widthBeforeCursor = $getWidthBeforeCursor(lineIndex, charIndex),
        indexOnOtherLine = $getIndexOnLine(lineIndex - 1, widthBeforeCursor),
        textBeforeCursor = _slice($textLines[lineIndex], 0, charIndex),
        missingNewlineOffset = this.missingNewlineOffset(lineIndex - 1);
    // return a negative offset
    return -$textLines[lineIndex - 1].length +
        indexOnOtherLine -
        textBeforeCursor.length +
        (1 - missingNewlineOffset);
  }

  /// for a given width it founds the matching character.
  /// @private
  int $getIndexOnLine(int lineIndex, double width) {
    final line = $textLines[lineIndex],
        lineLeftOffset = $getLineLeftOffset(lineIndex);
    var widthOfCharsOnLine = lineLeftOffset;
    var indexOnLine = 0;
    double charWidth;
    var foundMatch = false;

    for (var j = 0, jlen = line.length; j < jlen; j++) {
      charWidth = $$charBounds[lineIndex]![j].width;
      widthOfCharsOnLine += charWidth;
      if (widthOfCharsOnLine > width) {
        foundMatch = true;
        final leftEdge = widthOfCharsOnLine - charWidth,
            rightEdge = widthOfCharsOnLine,
            offsetFromLeftEdge = (leftEdge - width).abs(),
            offsetFromRightEdge = (rightEdge - width).abs();

        indexOnLine = offsetFromRightEdge < offsetFromLeftEdge ? j : j - 1;
        break;
      }
    }

    // reached end
    if (!foundMatch) {
      indexOnLine = line.length - 1;
    }

    return indexOnLine;
  }

  /// Moves cursor down
  /// @param {KeyboardEvent} e Event object
  void moveCursorDown(web.KeyboardEvent e) {
    if (selectionStart >= $text.length && selectionEnd >= $text.length) {
      return;
    }
    $moveCursorUpOrDown('Down', e);
  }

  /// Moves cursor up
  /// @param {KeyboardEvent} e Event object
  void moveCursorUp(web.KeyboardEvent e) {
    if (selectionStart == 0 && selectionEnd == 0) {
      return;
    }
    $moveCursorUpOrDown('Up', e);
  }

  /// Moves cursor up or down, fires the events
  /// @param {String} direction 'Up' or 'Down'
  /// @param {KeyboardEvent} e Event object
  void $moveCursorUpOrDown(String direction, web.KeyboardEvent e) {
    final isRight = $selectionDirection == RIGHT;
    final offset = direction == 'Up'
        ? getUpCursorOffset(e, isRight)
        : getDownCursorOffset(e, isRight);
    if (e.shiftKey) {
      moveCursorWithShift(offset);
    } else {
      moveCursorWithoutShift(offset);
    }
    if (offset != 0) {
      final max = text.length;
      selectionStart = capValue(0, selectionStart, max).toInt();
      selectionEnd = capValue(0, selectionEnd, max).toInt();
      // TODO fix: abort and init should be an alternative depending
      // on selectionStart/End being equal or different
      abortCursorAnimation();
      initDelayedCursor();
      $fireSelectionChanged();
      $updateTextarea();
    }
  }

  /// Moves cursor with shift
  /// @param {Number} offset
  bool moveCursorWithShift(int offset) {
    final newSelection = $selectionDirection == LEFT
        ? selectionStart + offset
        : selectionEnd + offset;
    setSelectionStartEndWithShift(
      selectionStart,
      selectionEnd,
      newSelection,
    );
    return offset != 0;
  }

  /// Moves cursor up without shift
  /// @param {Number} offset
  bool moveCursorWithoutShift(int offset) {
    if (offset < 0) {
      selectionStart += offset;
      selectionEnd = selectionStart;
    } else {
      selectionEnd += offset;
      selectionStart = selectionEnd;
    }
    return offset != 0;
  }

  /// Moves cursor left
  /// @param {KeyboardEvent} e Event object
  void moveCursorLeft(web.KeyboardEvent e) {
    if (selectionStart == 0 && selectionEnd == 0) {
      return;
    }
    $moveCursorLeftOrRight('Left', e);
  }

  int _getSelectionProp(String prop) =>
      prop == 'selectionStart' ? selectionStart : selectionEnd;

  void _setSelectionProp(String prop, int value) {
    if (prop == 'selectionStart') {
      selectionStart = value;
    } else {
      selectionEnd = value;
    }
  }

  /// @private
  /// @return {Boolean} true if a change happened
  ///
  /// @todo refactor not to use method name composition
  bool $move(web.KeyboardEvent e, String prop, String direction) {
    int? newValue;
    if (e.altKey) {
      newValue = direction == 'Left'
          ? findWordBoundaryLeft(_getSelectionProp(prop))
          : findWordBoundaryRight(_getSelectionProp(prop));
    } else if (e.metaKey || e.keyCode == 35 || e.keyCode == 36) {
      newValue = direction == 'Left'
          ? findLineBoundaryLeft(_getSelectionProp(prop))
          : findLineBoundaryRight(_getSelectionProp(prop));
    } else {
      _setSelectionProp(
          prop, _getSelectionProp(prop) + (direction == 'Left' ? -1 : 1));
      return true;
    }
    if (_getSelectionProp(prop) != newValue) {
      _setSelectionProp(prop, newValue);
      return true;
    }
    return false;
  }

  /// @private
  bool $moveLeft(web.KeyboardEvent e, String prop) {
    return $move(e, prop, 'Left');
  }

  /// @private
  bool $moveRight(web.KeyboardEvent e, String prop) {
    return $move(e, prop, 'Right');
  }

  /// Moves cursor left without keeping selection
  /// @param {KeyboardEvent} e
  bool moveCursorLeftWithoutShift(web.KeyboardEvent e) {
    var change = true;
    $selectionDirection = LEFT;

    // only move cursor when there is no selection,
    // otherwise we discard it, and leave cursor on same place
    if (selectionEnd == selectionStart && selectionStart != 0) {
      change = $moveLeft(e, 'selectionStart');
    }
    selectionEnd = selectionStart;
    return change;
  }

  /// Moves cursor left while keeping selection
  /// @param {KeyboardEvent} e
  bool? moveCursorLeftWithShift(web.KeyboardEvent e) {
    if ($selectionDirection == RIGHT && selectionStart != selectionEnd) {
      return $moveLeft(e, 'selectionEnd');
    } else if (selectionStart != 0) {
      $selectionDirection = LEFT;
      return $moveLeft(e, 'selectionStart');
    }
    return null;
  }

  /// Moves cursor right
  /// @param {KeyboardEvent} e Event object
  void moveCursorRight(web.KeyboardEvent e) {
    if (selectionStart >= $text.length && selectionEnd >= $text.length) {
      return;
    }
    $moveCursorLeftOrRight('Right', e);
  }

  /// Moves cursor right or Left, fires event
  /// @param {String} direction 'Left', 'Right'
  /// @param {KeyboardEvent} e Event object
  void $moveCursorLeftOrRight(String direction, web.KeyboardEvent e) {
    $currentCursorOpacity = 1;
    final bool? changed;
    if (direction == 'Left') {
      changed = e.shiftKey
          ? moveCursorLeftWithShift(e)
          : moveCursorLeftWithoutShift(e);
    } else {
      changed = e.shiftKey
          ? moveCursorRightWithShift(e)
          : moveCursorRightWithoutShift(e);
    }
    if (changed == true) {
      // TODO fix: abort and init should be an alternative depending
      // on selectionStart/End being equal or different
      abortCursorAnimation();
      initDelayedCursor();
      $fireSelectionChanged();
      $updateTextarea();
    }
  }

  /// Moves cursor right while keeping selection
  /// @param {KeyboardEvent} e
  bool? moveCursorRightWithShift(web.KeyboardEvent e) {
    if ($selectionDirection == LEFT && selectionStart != selectionEnd) {
      return $moveRight(e, 'selectionStart');
    } else if (selectionEnd != $text.length) {
      $selectionDirection = RIGHT;
      return $moveRight(e, 'selectionEnd');
    }
    return null;
  }

  /// Moves cursor right without keeping selection
  /// @param {KeyboardEvent} e Event object
  bool moveCursorRightWithoutShift(web.KeyboardEvent e) {
    var changed = true;
    $selectionDirection = RIGHT;

    if (selectionStart == selectionEnd) {
      changed = $moveRight(e, 'selectionStart');
      selectionEnd = selectionStart;
    } else {
      selectionStart = selectionEnd;
    }
    return changed;
  }
}

/// JS `Array.prototype.slice(start, end)` (clamped, end optional).
List<T> _slice<T>(List<T> list, int start, [int? end]) {
  final len = list.length;
  final from = start < 0 ? math.max(len + start, 0) : math.min(start, len);
  var to = end == null
      ? len
      : (end < 0 ? math.max(len + end, 0) : math.min(end, len));
  if (to < from) to = from;
  return list.sublist(from, to);
}
