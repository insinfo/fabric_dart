// Port of fabric.js `src/shapes/IText/IText.ts`.

import 'dart:js_interop';

import 'package:web/web.dart' as web;

import '../../canvas/canvas.dart';
import '../../common_methods.dart';
import '../../constants.dart';
import '../../util/internals/apply_canvas_transform.dart';
import '../../util/misc/dom.dart';
import '../object/fabric_object.dart';
import '../object/object.dart';
import '../text/constants.dart';
import '../text/styled_text.dart';
import '../text/text.dart';
import 'constants.dart' as itext_constants;
import 'i_text_behavior.dart';
import 'i_text_click_behavior.dart';

export 'i_text_behavior.dart' show CursorBoundaries, TextSelection;

/// TS: `CursorRenderingData`
class CursorRenderingData {
  CursorRenderingData({
    required this.color,
    required this.opacity,
    required this.left,
    required this.top,
    required this.width,
    required this.height,
  });

  Object? color;
  double opacity;
  double left;
  double top;
  double width;
  double height;
}

// Declare IText protected properties to workaround TS
final Map<String, dynamic> _protectedDefaultValues = <String, dynamic>{
  '_selectionDirection': null,
  '_reSpace': RegExp(r'\s|\r?\n'),
  'inCompositionMode': false,
};

Map<String, dynamic> iTextDefaultValues = <String, dynamic>{
  'selectionStart': 0,
  'selectionEnd': 0,
  'selectionColor': 'rgba(17,119,255,0.3)',
  'isEditing': false,
  'editable': true,
  'editingBorderColor': 'rgba(102,153,255,0.25)',
  'cursorWidth': 2.0,
  'cursorColor': '',
  'cursorDelay': 1000.0,
  'cursorDuration': 600.0,
  'caching': true,
  'hiddenTextareaContainer': null,
  'keysMap': itext_constants.keysMap,
  'keysMapRtl': itext_constants.keysMapRtl,
  'ctrlKeysMapDown': itext_constants.ctrlKeysMapDown,
  'ctrlKeysMapUp': itext_constants.ctrlKeysMapUp,
  ..._protectedDefaultValues,
};

/// @fires changed
/// @fires selection:changed
/// @fires editing:entered
/// @fires editing:exited
/// @fires dragstart
/// @fires drag drag event firing on the drag source
/// @fires dragend
/// @fires copy
/// @fires cut
/// @fires paste
///
/// #### Supported key combinations
/// ```
///   Move cursor:                    left, right, up, down
///   Select character:               shift + left, shift + right
///   Select text vertically:         shift + up, shift + down
///   Move cursor by word:            alt + left, alt + right
///   Select words:                   shift + alt + left, shift + alt + right
///   Move cursor to line start/end:  cmd + left, cmd + right or home, end
///   Select till start/end of line:  cmd + shift + left, cmd + shift + right or shift + home, shift + end
///   Jump to start/end of text:      cmd + up, cmd + down
///   Select till start/end of text:  cmd + shift + up, cmd + shift + down or shift + pgUp, shift + pgDown
///   Delete character:               backspace
///   Delete word:                    alt + backspace
///   Delete line:                    cmd + backspace
///   Forward delete:                 delete
///   Copy text:                      ctrl/cmd + c
///   Paste text:                     ctrl/cmd + v
///   Cut text:                       ctrl/cmd + x
///   Select entire text:             ctrl/cmd + a
///   Quit editing                    tab or esc
/// ```
///
/// #### Supported mouse/touch combination
/// ```
///   Position cursor:                click/touch
///   Create selection:               click/touch & drag
///   Create selection:               click & shift + click
///   Select word:                    double click
///   Select line:                    triple click
/// ```
class IText extends ITextClickBehavior {
  /// Color of text selection
  /// @type String
  String selectionColor = 'rgba(17,119,255,0.3)';

  /// Color of text cursor color in editing mode.
  /// if not set (default) will take color from the text.
  /// if set to a color value that fabric can understand, it will
  /// be used instead of the color of the text at the current position.
  /// @type String
  String cursorColor = '';

  String? compositionColor;

  /// Indicates whether internal text char widths can be cached
  /// @type Boolean
  bool caching = true;

  static Map<String, dynamic> ownDefaults = iTextDefaultValues;

  static Map<String, dynamic> getDefaults() => {
        ...FabricText.getDefaults(),
        ...IText.ownDefaults,
      };
  @override
  Map<String, dynamic> constructorGetDefaults() => IText.getDefaults();

  static const String classType = 'IText';
  @override
  String get constructorType => classType;

  @override
  String get type {
    final type = super.type;
    // backward compatibility
    return type == 'itext' ? 'i-text' : type;
  }

  /// Constructor
  /// @param {String} text Text string
  /// @param {Object} [options] Options object
  IText(String text, [Map<String, dynamic>? options])
      : super(text, <String, dynamic>{...IText.ownDefaults, ...?options}) {
    initBehavior();
  }

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'selectionColor':
        return selectionColor;
      case 'cursorColor':
        return cursorColor;
      case 'compositionColor':
        return compositionColor;
      case 'caching':
        return caching;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'selectionColor':
        selectionColor = '${value ?? ''}';
        break;
      case 'cursorColor':
        cursorColor = '${value ?? ''}';
        break;
      case 'compositionColor':
        compositionColor = value?.toString();
        break;
      case 'caching':
        caching = value == true;
        break;
      default:
        super.setProperty(key, value);
    }
  }

  /// While editing handle differently
  /// @private
  /// @param {string} key
  /// @param {*} value
  @override
  dynamic $set(String key, Object? value) {
    if (isEditing && $savedProps != null && $savedProps!.containsKey(key)) {
      $savedProps![key] = value;
      return this;
    }
    if (key == 'canvas') {
      final current = canvas;
      if (current is Canvas) {
        current.textEditingManager.remove(this);
      }
      if (value is Canvas) {
        value.textEditingManager.add(this);
      }
    }
    return super.$set(key, value);
  }

  /// Sets selection start (left boundary of a selection)
  /// @param {Number} index Index to set selection start to
  void setSelectionStart(int index) {
    index = index < 0 ? 0 : index;
    $updateAndFire('selectionStart', index);
  }

  /// Sets selection end (right boundary of a selection)
  /// @param {Number} index Index to set selection end to
  void setSelectionEnd(int index) {
    index = index > text.length ? text.length : index;
    $updateAndFire('selectionEnd', index);
  }

  /// @private
  /// @param {String} property 'selectionStart' or 'selectionEnd'
  /// @param {Number} index new position of property
  void $updateAndFire(String property, int index) {
    final current = property == 'selectionStart' ? selectionStart : selectionEnd;
    if (current != index) {
      $fireSelectionChanged();
      if (property == 'selectionStart') {
        selectionStart = index;
      } else {
        selectionEnd = index;
      }
    }
    $updateTextarea();
  }

  /// Fires the even of selection changed
  /// @private
  @override
  void $fireSelectionChanged() {
    fire('selection:changed');
    canvas?.fire('text:selection:changed', <String, dynamic>{'target': this});
  }

  /// Initialize text dimensions. Render all text on given context
  /// or on a offscreen canvas to get the text width with measureText.
  /// Updates this.width and this.height with the proper values.
  /// Does not return dimensions.
  /// @private
  @override
  void initDimensions() {
    if (isEditing) {
      initDelayedCursor();
    }
    super.initDimensions();
  }

  /// Gets style of a current selection/cursor (at the start position)
  /// if startIndex or endIndex are not provided, selectionStart or selectionEnd will be used.
  /// @param {Number} startIndex Start index to get styles at
  /// @param {Number} endIndex End index to get styles at, if not specified selectionEnd or startIndex + 1
  /// @param {Boolean} [complete] get full style or not
  /// @return {Array} styles an array with one, zero or more Style objects
  @override
  List<TextStyleDeclaration> getSelectionStyles(
      [int? startIndex, int? endIndex, bool? complete]) {
    return super.getSelectionStyles(
      startIndex ?? selectionStart,
      endIndex ?? selectionEnd,
      complete,
    );
  }

  /// Sets style of a current selection, if no selection exist, do not set anything.
  /// @param {Object} [styles] Styles object
  /// @param {Number} [startIndex] Start index to get styles at
  /// @param {Number} [endIndex] End index to get styles at, if not specified selectionEnd or startIndex + 1
  @override
  void setSelectionStyles(Map<String, dynamic> styles,
      [int? startIndex, int? endIndex]) {
    return super.setSelectionStyles(
      styles,
      startIndex ?? selectionStart,
      endIndex ?? selectionEnd,
    );
  }

  /// Returns 2d representation (lineIndex and charIndex) of cursor (or selection start)
  /// @param {Number} [selectionStart] Optional index. When not given, current selectionStart is used.
  /// @param {Boolean} [skipWrapping] consider the location for unwrapped lines. useful to manage styles.
  @override
  CursorLocation get2DCursorLocation([int? selectionStart, bool skipWrapping = false]) {
    return super
        .get2DCursorLocation(selectionStart ?? this.selectionStart, skipWrapping);
  }

  /// @private
  /// @param {CanvasRenderingContext2D} ctx Context to render on
  @override
  void render(web.CanvasRenderingContext2D ctx) {
    super.render(ctx);
    // clear the cursorOffsetCache, so we ensure to calculate once per renderCursor
    // the correct position but not at every cursor animation.
    cursorOffsetCache = null;
    renderCursorOrSelection();
  }

  /// @override block cursor/selection logic while rendering the exported canvas
  /// @todo this workaround should be replaced with a more robust solution
  @override
  web.HTMLCanvasElement toCanvasElement(
      [ObjectToCanvasElementOptions? options]) {
    final isEditing = this.isEditing;
    this.isEditing = false;
    final canvas = super.toCanvasElement(options);
    this.isEditing = isEditing;
    return canvas;
  }

  /// Renders cursor or selection (depending on what exists)
  /// it does on the contextTop. If contextTop is not available, do nothing.
  @override
  void renderCursorOrSelection() {
    if (!isEditing || this.canvas == null) {
      return;
    }
    final canvas = this.canvas as Canvas;
    final ctx = clearContextTop(true);
    if (ctx == null) {
      return;
    }
    final boundaries = $getCursorBoundaries();

    final ancestors = findAncestorsWithClipPath();
    final hasAncestorsWithClipping = ancestors.isNotEmpty;
    web.CanvasRenderingContext2D drawingCtx = ctx;
    web.HTMLCanvasElement? drawingCanvas;
    if (hasAncestorsWithClipping) {
      // we have some clipPath, we need to draw the selection on an intermediate layer.
      drawingCanvas = createCanvasElementFor(ctx.canvas);
      drawingCtx =
          drawingCanvas.getContext('2d')! as web.CanvasRenderingContext2D;
      applyCanvasTransform(drawingCtx, canvas);
      final m = calcTransformMatrix();
      drawingCtx.transform(m[0], m[1], m[2], m[3], m[4], m[5]);
    }

    if (selectionStart == selectionEnd && !inCompositionMode) {
      renderCursor(drawingCtx, boundaries);
    } else {
      renderSelection(drawingCtx, boundaries);
    }

    if (hasAncestorsWithClipping) {
      // we need a neutral context.
      // this won't work for nested clippaths in which a clippath
      // has its own clippath
      for (final ancestor in ancestors) {
        final clipPath = ancestor.clipPath!;
        final clippingCanvas = createCanvasElementFor(ctx.canvas);
        final clippingCtx =
            clippingCanvas.getContext('2d')! as web.CanvasRenderingContext2D;
        applyCanvasTransform(clippingCtx, canvas);
        // position the ctx in the center of the outer ancestor
        if (!clipPath.absolutePositioned) {
          final m = ancestor.calcTransformMatrix();
          clippingCtx.transform(m[0], m[1], m[2], m[3], m[4], m[5]);
        }
        clipPath.transform(clippingCtx);
        // we assign an empty drawing context, we don't plan to have this working for nested clippaths for now
        clipPath.drawObject(clippingCtx, true, DrawContext());
        drawClipPathOnCache(drawingCtx, clipPath, clippingCanvas);
      }
    }

    if (hasAncestorsWithClipping) {
      ctx.setTransform(1.toJS, 0, 0, 1, 0, 0);
      ctx.drawImage(drawingCanvas!, 0, 0);
    }

    canvas.contextTopDirty = true;
    ctx.restore();
  }

  /// Finds and returns an array of clip paths that are applied to the parent
  /// group(s) of the current FabricObject instance. The object's hierarchy is
  /// traversed upwards (from the current object towards the root of the canvas),
  /// checking each parent object for the presence of a `clipPath` that is not
  /// absolutely positioned.
  List<FabricObject> findAncestorsWithClipPath() {
    final clipPathAncestors = <FabricObject>[];
    FabricObject? obj = this;
    while (obj != null) {
      if (obj.clipPath != null) {
        clipPathAncestors.add(obj);
      }
      obj = obj.parent;
    }

    return clipPathAncestors;
  }

  /// Returns cursor boundaries (left, top, leftOffset, topOffset)
  /// left/top are left/top of entire text box
  /// leftOffset/topOffset are offset from that left/top point of a text box
  /// @private
  /// @param {number} [index] index from start
  /// @param {boolean} [skipCaching]
  @override
  CursorBoundaries $getCursorBoundaries(
      [int? index, bool skipCaching = false]) {
    index ??= selectionStart;
    final left = $getLeftOffset(),
        top = $getTopOffset(),
        offsets = $getCursorBoundariesOffsets(index, skipCaching);
    return CursorBoundaries(
      left: left,
      top: top,
      leftOffset: offsets.left,
      topOffset: offsets.top,
    );
  }

  /// Caches and returns cursor left/top offset relative to instance's center point
  /// @private
  /// @param {number} index index from start
  /// @param {boolean} [skipCaching]
  ({double left, double top}) $getCursorBoundariesOffsets(int index,
      [bool skipCaching = false]) {
    if (skipCaching) {
      return $$getCursorBoundariesOffsets(index);
    }
    if (cursorOffsetCache != null) {
      return cursorOffsetCache!;
    }
    return cursorOffsetCache = $$getCursorBoundariesOffsets(index);
  }

  /// Calculates cursor left/top offset relative to instance's center point
  /// @private
  /// @param {number} index index from start
  ({double left, double top}) $$getCursorBoundariesOffsets(int index) {
    double topOffset = 0, leftOffset = 0;
    final loc = get2DCursorLocation(index);
    final charIndex = loc.charIndex, lineIndex = loc.lineIndex;
    final textAlign = this.textAlign, direction = this.direction;
    for (var i = 0; i < lineIndex; i++) {
      topOffset += getHeightOfLine(i);
    }
    final lineLeftOffset = $getLineLeftOffset(lineIndex);
    final lineBounds = $$charBounds[lineIndex]!;
    final bound = charIndex >= 0 && charIndex < lineBounds.length
        ? lineBounds[charIndex]
        : null;
    if (bound != null) {
      leftOffset = bound.left;
    }
    if (charSpacing != 0 && charIndex == $textLines[lineIndex].length) {
      leftOffset -= $getWidthOfCharSpacing();
    }
    var left = lineLeftOffset + (leftOffset > 0 ? leftOffset : 0);

    if (direction == RTL) {
      if (textAlign == RIGHT ||
          textAlign == JUSTIFY ||
          textAlign == JUSTIFY_RIGHT) {
        left *= -1;
      } else if (textAlign == LEFT || textAlign == JUSTIFY_LEFT) {
        left = lineLeftOffset - (leftOffset > 0 ? leftOffset : 0);
      } else if (textAlign == CENTER || textAlign == JUSTIFY_CENTER) {
        left = lineLeftOffset - (leftOffset > 0 ? leftOffset : 0);
      }
    }
    return (top: topOffset, left: left);
  }

  /// Renders cursor on context Top, outside the animation cycle, on request
  /// Used for the drag/drop effect.
  /// If contextTop is not available, do nothing.
  void renderCursorAt(int selectionStart) {
    $renderCursor(
      (canvas! as Canvas).contextTop,
      $getCursorBoundaries(selectionStart, true),
      selectionStart,
    );
  }

  /// Renders cursor
  /// @param {Object} boundaries
  /// @param {CanvasRenderingContext2D} ctx transformed context to draw on
  void renderCursor(
      web.CanvasRenderingContext2D ctx, CursorBoundaries boundaries) {
    $renderCursor(ctx, boundaries, selectionStart);
  }

  /// Return the data needed to render the cursor for given selection start
  /// The left,top are relative to the object, while width and height are prescaled
  /// to look think with canvas zoom and object scaling,
  /// so they depend on canvas and object scaling
  CursorRenderingData getCursorRenderingData(
      [int? selectionStart, CursorBoundaries? boundaries]) {
    selectionStart ??= this.selectionStart;
    boundaries ??= $getCursorBoundaries(selectionStart);
    final cursorLocation = get2DCursorLocation(selectionStart),
        lineIndex = cursorLocation.lineIndex,
        charIndex =
            cursorLocation.charIndex > 0 ? cursorLocation.charIndex - 1 : 0,
        charHeight =
            toDouble(getValueOfPropertyAt(lineIndex, charIndex, 'fontSize')),
        multiplier = getObjectScaling().x * canvas!.getZoom(),
        cursorWidth = this.cursorWidth / multiplier,
        dy = toDouble(getValueOfPropertyAt(lineIndex, charIndex, 'deltaY')),
        topOffset = boundaries.topOffset +
            ((1 - $fontSizeFraction) * getHeightOfLine(lineIndex)) /
                lineHeight -
            charHeight * (1 - $fontSizeFraction);

    return CursorRenderingData(
      color: cursorColor.isNotEmpty
          ? cursorColor
          : getValueOfPropertyAt(lineIndex, charIndex, 'fill'),
      opacity: $currentCursorOpacity,
      left: boundaries.left + boundaries.leftOffset - cursorWidth / 2,
      top: topOffset + boundaries.top + dy,
      width: cursorWidth,
      height: charHeight,
    );
  }

  /// Render the cursor at the given selectionStart.
  /// @param {CanvasRenderingContext2D} ctx transformed context to draw on
  void $renderCursor(web.CanvasRenderingContext2D ctx,
      CursorBoundaries boundaries, int selectionStart) {
    final data = getCursorRenderingData(selectionStart, boundaries);
    final color = data.color;
    if (color is String) {
      ctx.fillStyle = color.toJS;
    } else if (color is JSAny) {
      ctx.fillStyle = color;
    }
    ctx.globalAlpha = data.opacity;
    ctx.fillRect(data.left, data.top, data.width, data.height);
  }

  /// Renders text selection
  /// @param {Object} boundaries Object with left/top/leftOffset/topOffset
  /// @param {CanvasRenderingContext2D} ctx transformed context to draw on
  void renderSelection(
      web.CanvasRenderingContext2D ctx, CursorBoundaries boundaries) {
    final TextSelection selection = (
      selectionStart: inCompositionMode
          ? hiddenTextarea!.selectionStart
          : selectionStart,
      selectionEnd:
          inCompositionMode ? hiddenTextarea!.selectionEnd : selectionEnd,
    );
    $renderSelection(ctx, selection, boundaries);
  }

  /// Renders drag start text selection
  @override
  void renderDragSourceEffect([web.DragEvent? e]) {
    final dragStartSelection =
        draggableTextDelegate.getDragStartSelection()!;
    $renderSelection(
      (canvas! as Canvas).contextTop,
      dragStartSelection,
      $getCursorBoundaries(dragStartSelection.selectionStart, true),
    );
  }

  @override
  void renderDropTargetEffect(web.DragEvent e) {
    final dragSelection = getSelectionStartFromPointer(e);
    renderCursorAt(dragSelection);
  }

  /// Renders text selection
  /// @private
  /// @param {{ selectionStart: number, selectionEnd: number }} selection
  /// @param {Object} boundaries Object with left/top/leftOffset/topOffset
  /// @param {CanvasRenderingContext2D} ctx transformed context to draw on
  void $renderSelection(web.CanvasRenderingContext2D ctx,
      TextSelection selection, CursorBoundaries boundaries) {
    final textAlign = this.textAlign, direction = this.direction;
    final selectionStart = selection.selectionStart,
        selectionEnd = selection.selectionEnd,
        isJustify = textAlign.contains(JUSTIFY),
        start = get2DCursorLocation(selectionStart),
        end = get2DCursorLocation(selectionEnd),
        startLine = start.lineIndex,
        endLine = end.lineIndex,
        startChar = start.charIndex < 0 ? 0 : start.charIndex,
        endChar = end.charIndex < 0 ? 0 : end.charIndex;

    for (var i = startLine; i <= endLine; i++) {
      final lineOffset = $getLineLeftOffset(i);
      var lineHeight = getHeightOfLine(i);
      double boxStart = 0, boxEnd = 0;

      if (i == startLine) {
        boxStart = $$charBounds[startLine]![startChar].left;
      }
      if (i >= startLine && i < endLine) {
        if (isJustify && !isEndOfWrapping(i)) {
          boxEnd = width;
        } else {
          final lineWidth = getLineWidth(i);
          boxEnd = lineWidth != 0 ? lineWidth : 5; // WTF is this 5?
        }
      } else if (i == endLine) {
        if (endChar == 0) {
          boxEnd = $$charBounds[endLine]![endChar].left;
        } else {
          final charSpacing = $getWidthOfCharSpacing();
          boxEnd = $$charBounds[endLine]![endChar - 1].left +
              $$charBounds[endLine]![endChar - 1].width -
              charSpacing;
        }
      }
      final realLineHeight = lineHeight;
      if (this.lineHeight < 1 || (i == endLine && this.lineHeight > 1)) {
        lineHeight /= this.lineHeight;
      }
      var drawStart = boundaries.left + lineOffset + boxStart;
      var drawHeight = lineHeight;
      double extraTop = 0;
      final drawWidth = boxEnd - boxStart;
      if (inCompositionMode) {
        final compositionColor = this.compositionColor;
        ctx.fillStyle =
            (compositionColor != null && compositionColor.isNotEmpty
                    ? compositionColor
                    : 'black')
                .toJS;
        drawHeight = 1;
        extraTop = lineHeight;
      } else {
        ctx.fillStyle = selectionColor.toJS;
      }
      if (direction == RTL) {
        if (textAlign == RIGHT ||
            textAlign == JUSTIFY ||
            textAlign == JUSTIFY_RIGHT) {
          drawStart = width - drawStart - drawWidth;
        } else if (textAlign == LEFT || textAlign == JUSTIFY_LEFT) {
          drawStart = boundaries.left + lineOffset - boxEnd;
        } else if (textAlign == CENTER || textAlign == JUSTIFY_CENTER) {
          drawStart = boundaries.left + lineOffset - boxEnd;
        }
      }
      ctx.fillRect(
        drawStart,
        boundaries.top + boundaries.topOffset + extraTop,
        drawWidth,
        drawHeight,
      );
      boundaries.topOffset += realLineHeight;
    }
  }

  /// High level function to know the height of the cursor.
  /// the currentChar is the one that precedes the cursor
  /// Returns fontSize of char at the current cursor
  /// Unused from the library, is for the end user
  /// @return {Number} Character font size
  double getCurrentCharFontSize() {
    final cp = $getCurrentCharIndex();
    return toDouble(getValueOfPropertyAt(cp.l, cp.c, 'fontSize'));
  }

  /// High level function to know the color of the cursor.
  /// the currentChar is the one that precedes the cursor
  /// Returns color (fill) of char at the current cursor
  /// if the text object has a pattern or gradient for filler, it will return that.
  /// Unused by the library, is for the end user
  /// @return {String | TFiller} Character color (fill)
  Object? getCurrentCharColor() {
    final cp = $getCurrentCharIndex();
    return getValueOfPropertyAt(cp.l, cp.c, FILL);
  }

  /// Returns the cursor position for the getCurrent.. functions
  /// @private
  ({int l, int c}) $getCurrentCharIndex() {
    final cursorPosition = get2DCursorLocation(selectionStart, true),
        charIndex =
            cursorPosition.charIndex > 0 ? cursorPosition.charIndex - 1 : 0;
    return (l: cursorPosition.lineIndex, c: charIndex);
  }

  @override
  void dispose() {
    exitEditingImpl();
    draggableTextDelegate.dispose();
    super.dispose();
  }

  /// Returns IText instance from an object representation
  /// (TS: inherited `FabricText.fromObject` with `this === IText`).
  static Future<IText> fromObject(Map<String, dynamic> object,
      [Map<String, dynamic>? options]) {
    return BaseFabricObject.$fromObject<IText>(
      FabricText.prepareStylesForFromObject(object),
      options: options,
      extraParam: 'text',
      createWithExtra: (text, opts) => IText('${text ?? ''}', opts),
    );
  }
}
