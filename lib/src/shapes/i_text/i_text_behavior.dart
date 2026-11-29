// Port of fabric.js `src/shapes/IText/ITextBehavior.ts`.

import 'dart:math' as math;

import 'package:web/web.dart' as web;

import '../../canvas/canvas.dart';
import '../../common_methods.dart';
import '../../constants.dart';
import '../../event_type_defs.dart';
import '../../point.dart';
import '../../util/animation/animate.dart' as anim;
import '../../util/animation/value_animation.dart';
import '../../util/dom_misc.dart';
import '../text/constants.dart';
import '../text/styled_text.dart';
import '../text/text.dart';

///  extend this regex to support non english languages
///
///  - ` `      Matches a SPACE character (char code 32).
///  - `\n`     Matches a LINE FEED character (char code 10).
///  - `\.`     Matches a "." character (char code 46).
///  - `,`      Matches a "," character (char code 44).
///  - `;`      Matches a ";" character (char code 59).
///  - `!`      Matches a "!" character (char code 33).
///  - `\?`     Matches a "?" character (char code 63).
///  - `\-`     Matches a "-" character (char code 45).
final RegExp _reNonWord = RegExp(r'[ \n\.,;!\?\-]');

/// JS `regex.test(undefined)` tests the string `'undefined'`.
bool _test(RegExp re, List<String> list, int index) =>
    re.hasMatch(index >= 0 && index < list.length ? list[index] : 'undefined');

/// TS: `ITextEvents` = `ObjectEvents & { 'selection:changed', changed,
/// 'editing:entered', 'editing:exited' }` (event names, documentation only).
const List<String> iTextEventNames = <String>[
  'selection:changed',
  'changed',
  'editing:entered',
  'editing:exited',
];

/// TS: `{ selectionStart: number; selectionEnd: number }`
typedef TextSelection = ({int selectionStart, int selectionEnd});

/// TS: `{ left: number; top: number; leftOffset: number; topOffset: number }`
/// (named `CursorBoundaries` in IText.ts).
class CursorBoundaries {
  CursorBoundaries({
    required this.left,
    required this.top,
    required this.leftOffset,
    required this.topOffset,
  });

  double left;
  double top;
  double leftOffset;
  double topOffset;

  @override
  String toString() =>
      'CursorBoundaries(left: $left, top: $top, leftOffset: $leftOffset, topOffset: $topOffset)';
}

/// TS: return value of `_calcTextareaPosition`.
typedef TextareaPosition = ({
  String left,
  String top,
  String? fontSize,
  double? charHeight,
});

abstract class ITextBehavior extends FabricText {
  ITextBehavior(super.text, [super.options]);

  // ---------------------------------------------------------------------
  // TS abstract declarations (`declare abstract ...`) made concrete here,
  // with the IText default values.
  // ---------------------------------------------------------------------

  /// Indicates whether text is in editing mode
  bool isEditing = false;

  /// Delay between cursor blink (in ms)
  double cursorDelay = 1000;

  /// Index where text selection starts (or where cursor is when there is no selection)
  int selectionStart = 0;

  /// Index where text selection ends
  int selectionEnd = 0;

  /// Duration of cursor fade in (in ms)
  double cursorDuration = 600;

  /// Indicates whether a text can be edited
  bool editable = true;

  /// Border color of text object while it's in editing mode
  String editingBorderColor = 'rgba(102,153,255,0.25)';

  int compositionStart = 0;
  int compositionEnd = 0;

  web.HTMLTextAreaElement? hiddenTextarea;

  /// Helps determining when the text is in composition, so that the cursor
  /// rendering is altered.
  bool inCompositionMode = false;

  RegExp $reSpace = RegExp(r'\s|\r?\n');
  ValueAnimation? _currentTickState;
  ValueAnimation? _currentTickCompleteState;
  double $currentCursorOpacity = 1;
  String? _textBeforeEdit;
  int $$selectionStartOnMouseDown = 0;

  /// Keeps track if the IText object was selected before the actual click.
  /// This because we want to delay enter editing by a click.
  bool selected = false;

  /// TS: `cursorOffsetCache: { left?: number; top?: number }`.
  /// PORT NOTE: the empty object `{}` is represented by `null`.
  ({double left, double top})? cursorOffsetCache;

  /// TS: `_savedProps?: { hasControls, borderColor, lockMovementX,
  /// lockMovementY, selectable, hoverCursor, defaultCursor?, moveCursor? }`
  Map<String, dynamic>? $savedProps;

  /// `'left' | 'right' | null`
  String? $selectionDirection;

  void initHiddenTextarea();
  void $fireSelectionChanged();
  void renderCursorOrSelection();
  int getSelectionStartFromPointer(web.Event e);
  CursorBoundaries $getCursorBoundaries([int? index, bool skipCaching = false]);

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'isEditing':
        return isEditing;
      case 'cursorDelay':
        return cursorDelay;
      case 'selectionStart':
        return selectionStart;
      case 'selectionEnd':
        return selectionEnd;
      case 'cursorDuration':
        return cursorDuration;
      case 'editable':
        return editable;
      case 'editingBorderColor':
        return editingBorderColor;
      case 'compositionStart':
        return compositionStart;
      case 'compositionEnd':
        return compositionEnd;
      case 'hiddenTextarea':
        return hiddenTextarea;
      case 'inCompositionMode':
        return inCompositionMode;
      case '_reSpace':
        return $reSpace;
      case '_currentTickState':
        return _currentTickState;
      case '_currentTickCompleteState':
        return _currentTickCompleteState;
      case '_currentCursorOpacity':
        return $currentCursorOpacity;
      case '_textBeforeEdit':
        return _textBeforeEdit;
      case '__selectionStartOnMouseDown':
        return $$selectionStartOnMouseDown;
      case 'selected':
        return selected;
      case 'cursorOffsetCache':
        return cursorOffsetCache;
      case '_savedProps':
        return $savedProps;
      case '_selectionDirection':
        return $selectionDirection;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'isEditing':
        isEditing = identical(value, true);
        break;
      case 'cursorDelay':
        cursorDelay = toDouble(value);
        break;
      case 'selectionStart':
        selectionStart = toDouble(value).toInt();
        break;
      case 'selectionEnd':
        selectionEnd = toDouble(value).toInt();
        break;
      case 'cursorDuration':
        cursorDuration = toDouble(value);
        break;
      case 'editable':
        editable = identical(value, true);
        break;
      case 'editingBorderColor':
        editingBorderColor = '${value ?? ''}';
        break;
      case 'compositionStart':
        compositionStart = toDouble(value).toInt();
        break;
      case 'compositionEnd':
        compositionEnd = toDouble(value).toInt();
        break;
      case 'hiddenTextarea':
        hiddenTextarea = value as web.HTMLTextAreaElement?;
        break;
      case 'inCompositionMode':
        inCompositionMode = identical(value, true);
        break;
      case '_reSpace':
        $reSpace = value as RegExp;
        break;
      case '_currentTickState':
        _currentTickState = value as ValueAnimation?;
        break;
      case '_currentTickCompleteState':
        _currentTickCompleteState = value as ValueAnimation?;
        break;
      case '_currentCursorOpacity':
        $currentCursorOpacity = toDouble(value);
        break;
      case '_textBeforeEdit':
        _textBeforeEdit = value as String?;
        break;
      case '__selectionStartOnMouseDown':
        $$selectionStartOnMouseDown = toDouble(value).toInt();
        break;
      case 'selected':
        selected = identical(value, true);
        break;
      case 'cursorOffsetCache':
        cursorOffsetCache = value as ({double left, double top})?;
        break;
      case '_savedProps':
        $savedProps = value as Map<String, dynamic>?;
        break;
      case '_selectionDirection':
        $selectionDirection = value as String?;
        break;
      default:
        super.setProperty(key, value);
    }
  }

  /// Initializes all the interactive behavior of IText
  ///
  /// PORT NOTE: TS binds `_tick` (`$tick`), `_onTickComplete` and
  /// `updateSelectionOnMouseMove` to `this`; Dart tear-offs are already bound.
  void initBehavior() {}

  @override
  bool onDeselect([Map<String, dynamic>? options]) {
    if (isEditing) {
      exitEditing();
    }
    selected = false;
    return super.onDeselect(options);
  }

  /// @private
  ValueAnimation $animateCursor({
    required double toValue,
    required double duration,
    double? delay,
    void Function(
            dynamic value, dynamic valueProgress, dynamic durationProgress)?
        onComplete,
  }) {
    return anim.animate(<String, dynamic>{
      'startValue': $currentCursorOpacity,
      'endValue': toValue,
      'duration': duration,
      'delay': delay,
      'onComplete': onComplete,
      'abort':
          (dynamic value, dynamic valueProgress, dynamic durationProgress) =>
              canvas == null ||
              // we do not want to animate a selection, only cursor
              selectionStart != selectionEnd,
      'onChange':
          (dynamic value, dynamic valueProgress, dynamic durationProgress) {
        $currentCursorOpacity = toDouble(value);
        renderCursorOrSelection();
      },
    }) as ValueAnimation;
  }

  /// changes the cursor from visible to invisible
  void $tick([double? delay]) {
    _currentTickState = $animateCursor(
      toValue: 0,
      duration: cursorDuration / 2,
      delay: math.max(delay ?? 0, 100),
      onComplete: (_, __, ___) => $onTickComplete(),
    );
  }

  /// Changes the cursor from invisible to visible
  void $onTickComplete() {
    _currentTickCompleteState?.abort();
    _currentTickCompleteState = $animateCursor(
      toValue: 1,
      duration: cursorDuration,
      onComplete: (_, __, ___) => $tick(),
    );
  }

  /// Initializes delayed cursor
  void initDelayedCursor([bool restart = false]) {
    abortCursorAnimation();
    $tick(restart ? 0 : cursorDelay);
  }

  /// Aborts cursor animation, clears all timeouts and clear textarea context if necessary
  void abortCursorAnimation() {
    var shouldClear = false;
    for (final cursorAnimation in [
      _currentTickState,
      _currentTickCompleteState
    ]) {
      if (cursorAnimation != null && !cursorAnimation.isDone()) {
        shouldClear = true;
        cursorAnimation.abort();
      }
    }

    $currentCursorOpacity = 1;

    //  make sure we clear context even if instance is not editing
    if (shouldClear) {
      clearContextTop();
    }
  }

  /// Restart tue cursor animation if either is in complete state ( between animations )
  /// or if it never started before
  void restartCursorIfNeeded() {
    if ([_currentTickState, _currentTickCompleteState].any((cursorAnimation) =>
        cursorAnimation == null || cursorAnimation.isDone())) {
      initDelayedCursor();
    }
  }

  /// Selects entire text
  ITextBehavior selectAll() {
    selectionStart = 0;
    selectionEnd = $text.length;
    $fireSelectionChanged();
    $updateTextarea();
    return this;
  }

  /// Selects entire text and updates the visual state
  void cmdAll() {
    selectAll();
    renderCursorOrSelection();
  }

  /// Returns selected text
  /// @return {String}
  String getSelectedText() {
    return $text
        .sublist(math.min(selectionStart, $text.length),
            math.min(math.max(selectionEnd, selectionStart), $text.length))
        .join('');
  }

  /// Find new selection index representing start of current word according to current selection index
  /// @param {Number} startFrom Current selection index
  /// @return {Number} New selection index
  int findWordBoundaryLeft(int startFrom) {
    var offset = 0, index = startFrom - 1;

    // remove space before cursor first
    if (_test($reSpace, $text, index)) {
      while (_test($reSpace, $text, index)) {
        offset++;
        index--;
      }
    }
    while (_test(RegExp(r'\S'), $text, index) && index > -1) {
      offset++;
      index--;
    }

    return startFrom - offset;
  }

  /// Find new selection index representing end of current word according to current selection index
  /// @param {Number} startFrom Current selection index
  /// @return {Number} New selection index
  int findWordBoundaryRight(int startFrom) {
    var offset = 0, index = startFrom;

    // remove space after cursor first
    if (_test($reSpace, $text, index)) {
      while (_test($reSpace, $text, index)) {
        offset++;
        index++;
      }
    }
    while (_test(RegExp(r'\S'), $text, index) && index < $text.length) {
      offset++;
      index++;
    }

    return startFrom + offset;
  }

  /// Find new selection index representing start of current line according to current selection index
  /// @param {Number} startFrom Current selection index
  /// @return {Number} New selection index
  int findLineBoundaryLeft(int startFrom) {
    var offset = 0, index = startFrom - 1;

    while (!_test(RegExp(r'\n'), $text, index) && index > -1) {
      offset++;
      index--;
    }

    return startFrom - offset;
  }

  /// Find new selection index representing end of current line according to current selection index
  /// @param {Number} startFrom Current selection index
  /// @return {Number} New selection index
  int findLineBoundaryRight(int startFrom) {
    var offset = 0, index = startFrom;

    while (!_test(RegExp(r'\n'), $text, index) && index < $text.length) {
      offset++;
      index++;
    }

    return startFrom + offset;
  }

  /// Finds index corresponding to beginning or end of a word
  /// @param {Number} selectionStart Index of a character
  /// @param {Number} direction 1 or -1
  /// @return {Number} Index of the beginning or end of a word
  int searchWordBoundary(int selectionStart, int direction) {
    final text = $text;
    // if we land on a space we move the cursor backwards
    // if we are searching boundary end we move the cursor backwards ONLY if we don't land on a line break
    var index = selectionStart > 0 &&
            _test($reSpace, text, selectionStart) &&
            (direction == -1 || !_test(reNewline, text, selectionStart - 1))
        ? selectionStart - 1
        : selectionStart;
    while (
        index > 0 && index < text.length && !_test(_reNonWord, text, index)) {
      index += direction;
    }
    if (direction == -1 && _test(_reNonWord, text, index)) {
      index++;
    }
    return index;
  }

  /// Selects the word that contains the char at index selectionStart
  /// @param {Number} selectionStart Index of a character
  void selectWord([int? selectionStart]) {
    selectionStart = selectionStart ?? this.selectionStart;
    // search backwards
    final newSelectionStart = searchWordBoundary(selectionStart, -1),
        // search forward
        newSelectionEnd = math.max(
          newSelectionStart,
          searchWordBoundary(selectionStart, 1),
        );

    this.selectionStart = newSelectionStart;
    selectionEnd = newSelectionEnd;
    $fireSelectionChanged();
    $updateTextarea();
    // remove next major, for now it renders twice :(
    renderCursorOrSelection();
  }

  /// Selects the line that contains selectionStart
  /// @param {Number} selectionStart Index of a character
  void selectLine([int? selectionStart]) {
    selectionStart = selectionStart ?? this.selectionStart;
    final newSelectionStart = findLineBoundaryLeft(selectionStart),
        newSelectionEnd = findLineBoundaryRight(selectionStart);

    this.selectionStart = newSelectionStart;
    selectionEnd = newSelectionEnd;
    $fireSelectionChanged();
    $updateTextarea();
  }

  /// Enters editing state
  void enterEditing([web.Event? e]) {
    if (isEditing || !editable) {
      return;
    }
    enterEditingImpl();
    fire('editing:entered', e != null ? <String, dynamic>{'e': e} : null);
    $fireSelectionChanged();
    final canvas = this.canvas;
    if (canvas != null) {
      canvas.fire('text:editing:entered', <String, dynamic>{
        'target': this,
        'e': e,
      });
      canvas.requestRenderAll();
    }
  }

  /// runs the actual logic that enter from editing state, see {@link enterEditing}
  void enterEditingImpl() {
    final canvas = this.canvas;
    if (canvas != null) {
      canvas.calcOffset();
      (canvas as Canvas).textEditingManager.exitTextEditing();
    }

    isEditing = true;

    initHiddenTextarea();
    hiddenTextarea!.focus();
    hiddenTextarea!.value = text;
    $updateTextarea();
    $saveEditingProps();
    $setEditingProps();
    _textBeforeEdit = text;

    $tick();
  }

  /// called by {@link Canvas#textEditingManager}
  void updateSelectionOnMouseMove(TPointerEvent e) {
    if (getActiveControl() != null) {
      return;
    }

    final el = hiddenTextarea!;
    // regain focus
    if (getDocumentFromElement(el)?.activeElement != el) {
      el.focus();
    }

    final newSelectionStart = getSelectionStartFromPointer(e),
        currentStart = selectionStart,
        currentEnd = selectionEnd;
    if ((newSelectionStart != $$selectionStartOnMouseDown ||
            currentStart == currentEnd) &&
        (currentStart == newSelectionStart ||
            currentEnd == newSelectionStart)) {
      return;
    }
    if (newSelectionStart > $$selectionStartOnMouseDown) {
      selectionStart = $$selectionStartOnMouseDown;
      selectionEnd = newSelectionStart;
    } else {
      selectionStart = newSelectionStart;
      selectionEnd = $$selectionStartOnMouseDown;
    }
    if (selectionStart != currentStart || selectionEnd != currentEnd) {
      $fireSelectionChanged();
      $updateTextarea();
      renderCursorOrSelection();
    }
  }

  /// @private
  void $setEditingProps() {
    hoverCursor = 'text';

    final canvas = this.canvas;
    if (canvas != null) {
      (canvas as Canvas).defaultCursor = canvas.moveCursor = 'text';
    }

    borderColor = editingBorderColor;
    hasControls = selectable = false;
    lockMovementX = lockMovementY = true;
  }

  /// convert from textarea to grapheme indexes
  TextSelection fromStringToGraphemeSelection(int start, int end, String text) {
    final smallerTextStart = _jsSlice(text, 0, start),
        graphemeStart = graphemeSplit(smallerTextStart).length;
    if (start == end) {
      return (selectionStart: graphemeStart, selectionEnd: graphemeStart);
    }
    final smallerTextEnd = _jsSlice(text, start, end),
        graphemeEnd = graphemeSplit(smallerTextEnd).length;
    return (
      selectionStart: graphemeStart,
      selectionEnd: graphemeStart + graphemeEnd,
    );
  }

  /// convert from fabric to textarea values
  TextSelection fromGraphemeToStringSelection(
      int start, int end, List<String> graphemes) {
    final smallerTextStart = _jsListSlice(graphemes, 0, start),
        graphemeStart = smallerTextStart.join('').length;
    if (start == end) {
      return (selectionStart: graphemeStart, selectionEnd: graphemeStart);
    }
    final smallerTextEnd = _jsListSlice(graphemes, start, end),
        graphemeEnd = smallerTextEnd.join('').length;
    return (
      selectionStart: graphemeStart,
      selectionEnd: graphemeStart + graphemeEnd,
    );
  }

  /// @private
  void $updateTextarea() {
    cursorOffsetCache = null;
    if (hiddenTextarea == null) {
      return;
    }
    if (!inCompositionMode) {
      final newSelection = fromGraphemeToStringSelection(
        selectionStart,
        selectionEnd,
        $text,
      );
      hiddenTextarea!.selectionStart = newSelection.selectionStart;
      hiddenTextarea!.selectionEnd = newSelection.selectionEnd;
    }
    updateTextareaPosition();
  }

  /// This function updates the text value from the hidden textarea and recalculates the text bounding box
  /// size and position.
  /// It is called by fabricJS internals, do not use it directly.
  /// @private
  void updateFromTextArea() {
    final hiddenTextarea = this.hiddenTextarea,
        direction = this.direction,
        textAlign = this.textAlign,
        inCompositionMode = this.inCompositionMode;
    if (hiddenTextarea == null) {
      return;
    }
    // we want to anchor the textarea position depending on text alignment
    // or in case of text justify depending on ltr/rtl direction.
    // this.textAlign.replace('justify-', '') leverages the fact that our textAlign values all contain the word left/right/center,
    // that match the originX values.
    final String anchorX = textAlign == JUSTIFY
        ? (direction == LTR ? LEFT : RIGHT)
        : textAlign.replaceFirst('justify-', '');
    final originalPosition = getPositionByOrigin(anchorX, TOP);
    cursorOffsetCache = null;
    text = hiddenTextarea.value;
    set('dirty', true);
    initDimensions();
    setPositionByOrigin(originalPosition, anchorX, TOP);
    setCoords();
    final newSelection = fromStringToGraphemeSelection(
      hiddenTextarea.selectionStart,
      hiddenTextarea.selectionEnd,
      hiddenTextarea.value,
    );
    selectionEnd = selectionStart = newSelection.selectionEnd;
    if (!inCompositionMode) {
      selectionStart = newSelection.selectionStart;
    }
    updateTextareaPosition();
  }

  /// @private
  void updateTextareaPosition() {
    if (selectionStart == selectionEnd) {
      final style = $calcTextareaPosition();
      hiddenTextarea!.style.left = style.left;
      hiddenTextarea!.style.top = style.top;
    }
  }

  /// @private
  /// @return {Object} style contains style for hiddenTextarea
  TextareaPosition $calcTextareaPosition() {
    if (this.canvas == null) {
      return (left: '1px', top: '1px', fontSize: null, charHeight: null);
    }
    final canvas = this.canvas as Canvas;
    final desiredPosition =
            inCompositionMode ? compositionStart : selectionStart,
        boundaries = $getCursorBoundaries(desiredPosition),
        cursorLocation = get2DCursorLocation(desiredPosition),
        lineIndex = cursorLocation.lineIndex,
        charIndex = cursorLocation.charIndex,
        charHeight =
            toDouble(getValueOfPropertyAt(lineIndex, charIndex, 'fontSize')) *
                lineHeight,
        leftOffset = boundaries.leftOffset,
        retinaScaling = getCanvasRetinaScaling(),
        upperCanvas = canvas.upperCanvasEl,
        upperCanvasWidth = upperCanvas.width / retinaScaling,
        upperCanvasHeight = upperCanvas.height / retinaScaling,
        maxWidth = upperCanvasWidth - charHeight,
        maxHeight = upperCanvasHeight - charHeight;

    final p = Point(
      boundaries.left + leftOffset,
      boundaries.top + boundaries.topOffset + charHeight,
    )
        .transform(calcTransformMatrix())
        .transform(canvas.viewportTransform)
        .multiply(
          Point(
            upperCanvas.clientWidth / upperCanvasWidth,
            upperCanvas.clientHeight / upperCanvasHeight,
          ),
        );

    if (p.x < 0) {
      p.x = 0;
    }
    if (p.x > maxWidth) {
      p.x = maxWidth;
    }
    if (p.y < 0) {
      p.y = 0;
    }
    if (p.y > maxHeight) {
      p.y = maxHeight;
    }

    // add canvas offset on document
    p.x += canvas.$offset.left;
    p.y += canvas.$offset.top;

    return (
      left: '${_jsNum(p.x)}px',
      top: '${_jsNum(p.y)}px',
      fontSize: '${_jsNum(charHeight)}px',
      charHeight: charHeight,
    );
  }

  /// @private
  void $saveEditingProps() {
    final canvas = this.canvas as Canvas?;
    $savedProps = <String, dynamic>{
      'hasControls': hasControls,
      'borderColor': borderColor,
      'lockMovementX': lockMovementX,
      'lockMovementY': lockMovementY,
      'hoverCursor': hoverCursor,
      'selectable': selectable,
      'defaultCursor': canvas?.defaultCursor,
      'moveCursor': canvas?.moveCursor,
    };
  }

  /// @private
  void $restoreEditingProps() {
    final savedProps = $savedProps;
    if (savedProps == null) {
      return;
    }

    hoverCursor = savedProps['hoverCursor'] as String?;
    hasControls = savedProps['hasControls'] as bool;
    borderColor = savedProps['borderColor'] as String;
    selectable = savedProps['selectable'] as bool;
    lockMovementX = savedProps['lockMovementX'] as bool;
    lockMovementY = savedProps['lockMovementY'] as bool;

    final canvas = this.canvas;
    if (canvas is Canvas) {
      final defaultCursor = savedProps['defaultCursor'] as String?;
      final moveCursor = savedProps['moveCursor'] as String?;
      canvas.defaultCursor = (defaultCursor != null && defaultCursor.isNotEmpty)
          ? defaultCursor
          : canvas.defaultCursor;
      canvas.moveCursor = (moveCursor != null && moveCursor.isNotEmpty)
          ? moveCursor
          : canvas.moveCursor;
    }

    $savedProps = null;
  }

  /// runs the actual logic that exits from editing state, see {@link exitEditing}
  /// But it does not fire events
  void exitEditingImpl() {
    final hiddenTextarea = this.hiddenTextarea;
    selected = false;
    isEditing = false;

    if (hiddenTextarea != null) {
      hiddenTextarea.blur();
      hiddenTextarea.parentNode?.removeChild(hiddenTextarea);
    }
    this.hiddenTextarea = null;
    abortCursorAnimation();
    if (selectionStart != selectionEnd) {
      clearContextTop();
    }
    selectionEnd = selectionStart;
    $restoreEditingProps();
    if ($forceClearCache) {
      initDimensions();
      setCoords();
    }
  }

  /// Exits from editing state and fires relevant events
  ITextBehavior exitEditing() {
    final isTextChanged = _textBeforeEdit != text;
    exitEditingImpl();

    fire('editing:exited');
    if (isTextChanged) {
      fire(MODIFIED);
    }
    final canvas = this.canvas;
    if (canvas != null) {
      canvas.fire('text:editing:exited', <String, dynamic>{
        'target': this,
      });
      // todo: evaluate add an action to this event
      if (isTextChanged) {
        canvas.fire('object:modified', <String, dynamic>{'target': this});
      }
    }
    return this;
  }

  /// @private
  void $removeExtraneousStyles() {
    for (final prop in sortedIntKeys(styles)) {
      if (prop < 0 || prop >= $textLines.length) {
        styles.remove(prop);
      }
    }
  }

  /// remove and reflow a style block from start to end.
  /// @param {Number} start linear start position for removal (included in removal)
  /// @param {Number} end linear end position for removal ( excluded from removal )
  void removeStyleFromTo(int start, int end) {
    final startLoc = get2DCursorLocation(start, true),
        endLoc = get2DCursorLocation(end, true);
    final lineStart = startLoc.lineIndex,
        charStart = startLoc.charIndex,
        lineEnd = endLoc.lineIndex,
        charEnd = endLoc.charIndex;
    if (lineStart == lineEnd) {
      // remove and shift left on the same line
      if (styles[lineStart] != null) {
        final styleObj = styles[lineStart]!;
        final diff = charEnd - charStart;
        for (var i = charStart; i < charEnd; i++) {
          styleObj.remove(i);
        }
        for (final numericChar in sortedIntKeys(styles[lineStart]!)) {
          if (!styleObj.containsKey(numericChar)) continue;
          if (numericChar >= charEnd) {
            styleObj[numericChar - diff] = styleObj[numericChar]!;
            styleObj.remove(numericChar);
          }
        }
      }
    } else {
      // step1 remove the trailing of lineStart
      if (styles[lineStart] != null) {
        for (var i = charStart;
            i < $unwrappedTextLines[lineStart].length;
            i++) {
          styles[lineStart]!.remove(i);
        }
      }
      // step2 move the trailing of lineEnd to lineStart if needed
      if (styles[lineEnd] != null) {
        for (var i = charEnd; i < $unwrappedTextLines[lineEnd].length; i++) {
          final styleObj = styles[lineEnd]![i];
          if (styleObj != null) {
            styles[lineStart] ??= <int, TextStyleDeclaration>{};
            styles[lineStart]![charStart + i - charEnd] = styleObj;
          }
        }
      }
      // step3 detects lines will be completely removed.
      for (var i = lineStart + 1; i <= lineEnd; i++) {
        styles.remove(i);
      }
      // step4 shift remaining lines.
      shiftLineStyles(lineEnd, lineStart - lineEnd);
    }
  }

  /// Shifts line styles up or down
  /// @param {Number} lineIndex Index of a line
  /// @param {Number} offset Can any number?
  void shiftLineStyles(int lineIndex, int offset) {
    final clonedStyles = Map<int, Map<int, TextStyleDeclaration>>.of(styles);
    for (final numericLine in sortedIntKeys(styles)) {
      if (numericLine > lineIndex) {
        final cloned = clonedStyles[numericLine];
        if (cloned != null) {
          styles[numericLine + offset] = cloned;
        } else {
          // JS: assigning `undefined` keeps the key with an undefined value
          styles.remove(numericLine + offset);
        }
        if (clonedStyles[numericLine - offset] == null) {
          styles.remove(numericLine);
        }
      }
    }
  }

  /// Handle insertion of more consecutive style lines for when one or more
  /// newlines gets added to the text. Since current style needs to be shifted
  /// first we shift the current style of the number lines needed, then we add
  /// new lines from the last to the first.
  /// @param {Number} lineIndex Index of a line
  /// @param {Number} charIndex Index of a char
  /// @param {Number} qty number of lines to add
  /// @param {Array} copiedStyle Array of objects styles
  void insertNewlineStyleObject(
    int lineIndex,
    int charIndex,
    int qty, [
    Map<int, TextStyleDeclaration>? copiedStyle,
  ]) {
    final newLineStyles = <int, TextStyleDeclaration>{};
    final originalLineLength = $unwrappedTextLines[lineIndex].length;
    final isEndOfLine = originalLineLength == charIndex;

    var someStyleIsCarryingOver = false;
    if (qty == 0) qty = 1;
    shiftLineStyles(lineIndex, qty);
    final currentCharStyle = styles[lineIndex] != null
        ? styles[lineIndex]![charIndex == 0 ? charIndex : charIndex - 1]
        : null;

    // we clone styles of all chars
    // after cursor onto the current line
    final lineStyles = styles[lineIndex];
    if (lineStyles != null) {
      for (final numIndex in sortedIntKeys(lineStyles)) {
        if (!lineStyles.containsKey(numIndex)) continue;
        if (numIndex >= charIndex) {
          someStyleIsCarryingOver = true;
          newLineStyles[numIndex - charIndex] = lineStyles[numIndex]!;
          // remove lines from the previous line since they're on a new line now
          if (!(isEndOfLine && charIndex == 0)) {
            lineStyles.remove(numIndex);
          }
        }
      }
    }
    var styleCarriedOver = false;
    if (someStyleIsCarryingOver && !isEndOfLine) {
      // if is end of line, the extra style we copied
      // is probably not something we want
      styles[lineIndex + qty] = newLineStyles;
      styleCarriedOver = true;
    }
    if (styleCarriedOver || originalLineLength > charIndex) {
      // skip the last line of since we already prepared it.
      // or contains text without style that we don't want to style
      // just because it changed lines
      qty--;
    }
    // for the all the lines or all the other lines
    // we clone current char style onto the next (otherwise empty) line
    while (qty > 0) {
      if (copiedStyle != null && copiedStyle[qty - 1] != null) {
        styles[lineIndex + qty] = <int, TextStyleDeclaration>{
          0: <String, dynamic>{...copiedStyle[qty - 1]!},
        };
      } else if (currentCharStyle != null) {
        styles[lineIndex + qty] = <int, TextStyleDeclaration>{
          0: <String, dynamic>{...currentCharStyle},
        };
      } else {
        styles.remove(lineIndex + qty);
      }
      qty--;
    }
    $forceClearCache = true;
  }

  /// Inserts style object for a given line/char index
  /// @param {Number} lineIndex Index of a line
  /// @param {Number} charIndex Index of a char
  /// @param {Number} quantity number Style object to insert, if given
  /// @param {Array} copiedStyle array of style objects
  void insertCharStyleObject(
    int lineIndex,
    int charIndex,
    int quantity, [
    List<TextStyleDeclaration?>? copiedStyle,
  ]) {
    final currentLineStyles = styles[lineIndex],
        currentLineStylesCloned = currentLineStyles != null
            ? Map<int, TextStyleDeclaration>.of(currentLineStyles)
            : <int, TextStyleDeclaration>{};

    if (quantity == 0) quantity = 1;
    // shift all char styles by quantity forward
    // 0,1,2,3 -> (charIndex=2) -> 0,1,3,4 -> (insert 2) -> 0,1,2,3,4
    for (final numericIndex in sortedIntKeys(currentLineStylesCloned)) {
      if (numericIndex >= charIndex) {
        currentLineStyles![numericIndex + quantity] =
            currentLineStylesCloned[numericIndex]!;
        // only delete the style if there was nothing moved there
        if (currentLineStylesCloned[numericIndex - quantity] == null) {
          currentLineStyles.remove(numericIndex);
        }
      }
    }
    $forceClearCache = true;
    if (copiedStyle != null) {
      while (quantity-- > 0) {
        final copied =
            quantity < copiedStyle.length ? copiedStyle[quantity] : null;
        if (copied == null || copied.isEmpty) {
          // PORT NOTE: TS `Object.keys(undefined)` would throw here.
          continue;
        }
        styles[lineIndex] ??= <int, TextStyleDeclaration>{};
        styles[lineIndex]![charIndex + quantity] = <String, dynamic>{
          ...copied,
        };
      }
      return;
    }
    if (currentLineStyles == null) {
      return;
    }
    final newStyle = currentLineStyles[charIndex != 0 ? charIndex - 1 : 1];
    while (newStyle != null && quantity-- > 0) {
      styles[lineIndex]![charIndex + quantity] = <String, dynamic>{
        ...newStyle,
      };
    }
  }

  /// Inserts style object(s)
  /// @param {Array} insertedText Characters at the location where style is inserted
  /// @param {Number} start cursor index for inserting style
  /// @param {Array} [copiedStyle] array of style objects to insert.
  void insertNewStyleBlock(
    List<String> insertedText,
    int start, [
    List<TextStyleDeclaration?>? copiedStyle,
  ]) {
    final cursorLoc = get2DCursorLocation(start, true), addedLines = <int>[0];
    var linesLength = 0;
    // get an array of how many char per lines are being added.
    for (var i = 0; i < insertedText.length; i++) {
      if (insertedText[i] == '\n') {
        linesLength++;
        addedLines.add(0);
      } else {
        addedLines[linesLength]++;
      }
    }
    // for the first line copy the style from the current char position.
    if (addedLines[0] > 0) {
      insertCharStyleObject(
        cursorLoc.lineIndex,
        cursorLoc.charIndex,
        addedLines[0],
        copiedStyle,
      );
      copiedStyle = copiedStyle != null
          ? _jsListSlice(copiedStyle, addedLines[0] + 1)
          : null;
    }
    if (linesLength != 0) {
      insertNewlineStyleObject(
        cursorLoc.lineIndex,
        cursorLoc.charIndex + addedLines[0],
        linesLength,
      );
    }
    int i;
    for (i = 1; i < linesLength; i++) {
      if (addedLines[i] > 0) {
        insertCharStyleObject(
          cursorLoc.lineIndex + i,
          0,
          addedLines[i],
          copiedStyle,
        );
      } else if (copiedStyle != null) {
        // this test is required in order to close #6841
        // when a pasted buffer begins with a newline then
        // this.styles[cursorLoc.lineIndex + i] and copiedStyle[0]
        // may be undefined for some reason
        if (styles[cursorLoc.lineIndex + i] != null &&
            copiedStyle.isNotEmpty &&
            copiedStyle[0] != null) {
          styles[cursorLoc.lineIndex + i]![0] = copiedStyle[0]!;
        }
      }
      copiedStyle = copiedStyle != null
          ? _jsListSlice(copiedStyle, addedLines[i] + 1)
          : null;
    }
    if (i < addedLines.length && addedLines[i] > 0) {
      insertCharStyleObject(
        cursorLoc.lineIndex + i,
        0,
        addedLines[i],
        copiedStyle,
      );
    }
  }

  /// Removes characters from start/end
  /// start/end ar per grapheme position in _text array.
  ///
  /// @param {Number} start
  /// @param {Number} end default to start + 1
  void removeChars(int start, [int? end]) {
    end ??= start + 1;
    removeStyleFromTo(start, end);
    final from = math.min(math.max(start, 0), $text.length);
    final to = math.min(math.max(end, from), $text.length);
    $text.removeRange(from, to);
    text = $text.join('');
    set('dirty', true);
    initDimensions();
    setCoords();
    $removeExtraneousStyles();
    $syncTextareaValue();
  }

  /// insert characters at start position, before start position.
  /// start  equal 1 it means the text get inserted between actual grapheme 0 and 1
  /// if style array is provided, it must be as the same length of text in graphemes
  /// if end is provided and is bigger than start, old text is replaced.
  /// start/end ar per grapheme position in _text array.
  ///
  /// @param {String} text text to insert
  /// @param {Array} style array of style objects
  /// @param {Number} start
  /// @param {Number} end default to start + 1
  void insertChars(
    String text,
    List<TextStyleDeclaration?>? style,
    int start, [
    int? end,
  ]) {
    end ??= start;
    if (end > start) {
      removeStyleFromTo(start, end);
    }
    final graphemes = graphemeSplit(text);
    insertNewStyleBlock(graphemes, start, style);
    $text = <String>[
      ..._jsListSlice($text, 0, start),
      ...graphemes,
      ..._jsListSlice($text, end),
    ];
    this.text = $text.join('');
    set('dirty', true);
    initDimensions();
    setCoords();
    $removeExtraneousStyles();
    $syncTextareaValue();
  }

  /// Writes the text to the hidden textarea after a change that did not come from it,
  /// or the next input event would restore the old textarea value.
  /// @private
  void $syncTextareaValue() {
    if (hiddenTextarea != null) {
      hiddenTextarea!.value = text;
      // writing the value moves the textarea caret to the end
      $updateTextarea();
    }
  }

  /// Set the selectionStart and selectionEnd according to the new position of cursor
  /// mimic the key - mouse navigation when shift is pressed.
  void setSelectionStartEndWithShift(int start, int end, int newSelection) {
    if (newSelection <= start) {
      if (end == start) {
        $selectionDirection = LEFT;
      } else if ($selectionDirection == RIGHT) {
        $selectionDirection = LEFT;
        selectionEnd = start;
      }
      selectionStart = newSelection;
    } else if (newSelection > start && newSelection < end) {
      if ($selectionDirection == RIGHT) {
        selectionEnd = newSelection;
      } else {
        selectionStart = newSelection;
      }
    } else {
      // newSelection is > selection start and end
      if (end == start) {
        $selectionDirection = RIGHT;
      } else if ($selectionDirection == LEFT) {
        $selectionDirection = RIGHT;
        selectionStart = end;
      }
      selectionEnd = newSelection;
    }
  }
}

/// JS `String.prototype.slice(start, end)` (clamped, end optional).
String _jsSlice(String s, int start, [int? end]) {
  final len = s.length;
  var from = start < 0 ? math.max(len + start, 0) : math.min(start, len);
  var to = end == null
      ? len
      : (end < 0 ? math.max(len + end, 0) : math.min(end, len));
  if (to < from) to = from;
  return s.substring(from, to);
}

/// JS `Array.prototype.slice(start, end)` (clamped, end optional).
List<T> _jsListSlice<T>(List<T> list, int start, [int? end]) {
  final len = list.length;
  final from = start < 0 ? math.max(len + start, 0) : math.min(start, len);
  var to = end == null
      ? len
      : (end < 0 ? math.max(len + end, 0) : math.min(end, len));
  if (to < from) to = from;
  return list.sublist(from, to);
}

String _jsNum(double v) {
  if (v == v.truncateToDouble() && v.abs() < 1e21) {
    return v.toInt().toString();
  }
  return v.toString();
}
