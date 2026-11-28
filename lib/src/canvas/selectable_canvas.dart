// Port of fabric.js `src/canvas/SelectableCanvas.ts`.

import 'dart:js_interop';
import 'dart:math' as math;

import 'package:web/web.dart' as web;

import '../brushes/base_brush.dart';
import '../collection.dart';
import '../common_methods.dart';
import '../constants.dart';
import '../controls/drag.dart';
import '../controls/util.dart';
import '../event_type_defs.dart';
import '../intersection.dart';
import '../point.dart';
import '../shapes/active_selection.dart';
import '../shapes/object/fabric_object.dart';
import '../typedefs.dart';
import '../util/dom_event.dart';
import '../util/misc/cos.dart';
import '../util/misc/dom.dart';
import '../util/misc/is_transparent.dart';
import '../util/misc/object_transforms.dart';
import '../util/misc/pick.dart';
import '../util/misc/plane_change.dart';
import '../util/misc/radians_degrees_conversion.dart';
import '../util/misc/sin.dart';
import '../util/type_assertions.dart';
import 'canvas_options.dart';
import 'dom_managers/canvas_dom_manager.dart';
import 'dom_managers/util.dart';
import 'static_canvas.dart';

/// TS: `type TargetsInfo = { target?: FabricObject; subTargets: FabricObject[]; }`
class TargetsInfo {
  TargetsInfo({this.target, List<FabricObject>? subTargets})
      : subTargets = subTargets ?? <FabricObject>[];

  FabricObject? target;
  List<FabricObject> subTargets;
}

/// TS: `TargetsInfoWithContainer`
class TargetsInfoWithContainer extends TargetsInfo {
  TargetsInfoWithContainer({super.target, super.subTargets, this.container});

  // the target we think is the most continuing the selection action.
  // could be hoveredTarget or the currently selected object
  // (target)

  // the nested targets under the pointer for container
  // (subTargets)

  // the container for target, or target itself if there are no selectable nested targets
  FabricObject? container;
}

/// TS: `FullTargetsInfoWithContainer = TargetsInfoWithContainer & {...}`
class FullTargetsInfoWithContainer extends TargetsInfoWithContainer {
  FullTargetsInfoWithContainer({
    super.target,
    super.subTargets,
    super.container,
    this.currentTarget,
    this.currentContainer,
    List<FabricObject>? currentSubTargets,
  }) : currentSubTargets = currentSubTargets ?? <FabricObject>[];

  /// TS: `{ ...info, currentSubTargets, currentContainer, currentTarget }`
  FullTargetsInfoWithContainer.from(
    TargetsInfoWithContainer info, {
    required List<FabricObject> currentSubTargets,
    FabricObject? currentContainer,
    FabricObject? currentTarget,
  }) : this(
          target: info.target,
          subTargets: info.subTargets,
          container: info.container,
          currentTarget: currentTarget,
          currentContainer: currentContainer,
          currentSubTargets: currentSubTargets,
        );

  /// TS: `{ ...this }` (shallow copy)
  FullTargetsInfoWithContainer copy() => FullTargetsInfoWithContainer(
        target: target,
        subTargets: subTargets,
        container: container,
        currentTarget: currentTarget,
        currentContainer: currentContainer,
        currentSubTargets: currentSubTargets,
      );

  // hoveredTarget
  FabricObject? currentTarget;
  // the container for hoveredTarget, or container itself
  FabricObject? currentContainer;
  // nested targets of current container
  List<FabricObject> currentSubTargets;
}

/// TS: the `_groupSelector` object literal.
/// x, y, deltaX and deltaY are in scene plane
class TGroupSelector {
  TGroupSelector({
    required this.x,
    required this.y,
    required this.deltaX,
    required this.deltaY,
  });

  double x;
  double y;
  double deltaX;
  double deltaY;
}

/// Canvas class
/// @class Canvas
/// @extends StaticCanvas
/// @see {@link http://fabric5.fabricjs.com/fabric-intro-part-1#canvas}
///
/// @fires object:modified at the end of a transform
/// @fires object:rotating while an object is being rotated from the control
/// @fires object:scaling while an object is being scaled by controls
/// @fires object:moving while an object is being dragged
/// @fires object:skewing while an object is being skewed from the controls
///
/// @fires before:transform before a transform is is started
/// @fires before:selection:cleared
/// @fires selection:cleared
/// @fires selection:updated
/// @fires selection:created
///
/// @fires path:created after a drawing operation ends and the path is added
/// @fires mouse:down
/// @fires mouse:move
/// @fires mouse:up
/// @fires mouse:down:before  on mouse down, before the inner fabric logic runs
/// @fires mouse:move:before on mouse move, before the inner fabric logic runs
/// @fires mouse:up:before on mouse up, before the inner fabric logic runs
/// @fires mouse:over
/// @fires mouse:out
/// @fires mouse:dblclick whenever a native dbl click event fires on the canvas.
///
/// @fires dragover
/// @fires dragenter
/// @fires dragleave
/// @fires drag:enter object drag enter
/// @fires drag:leave object drag leave
/// @fires drop:before before drop event. Prepare for the drop event (same native event).
/// @fires drop
/// @fires drop:after after drop event. Run logic on canvas after event has been accepted/declined (same native event).
///
/// @fires after:render at the end of the render process, receives the context in the callback
/// @fires before:render at start the render process, receives the context in the callback
///
/// @fires contextmenu:before
/// @fires contextmenu
class SelectableCanvas extends StaticCanvas {
  // transform config
  bool uniformScaling = true;
  TOptionalModifierKey uniScaleKey = 'shiftKey';
  bool centeredScaling = false;
  bool centeredRotation = false;
  TOptionalModifierKey centeredKey = 'altKey';
  TOptionalModifierKey altActionKey = 'shiftKey';

  // selection config
  bool selection = true;

  /// `String?` (a [ModifierKey]) or `List<String>` of modifier keys.
  Object? selectionKey = 'shiftKey';
  TOptionalModifierKey altSelectionKey;
  String selectionColor = 'rgba(100, 100, 255, 0.3)';
  List<double> selectionDashArray = <double>[];
  String selectionBorderColor = 'rgba(255, 255, 255, 0.3)';
  double selectionLineWidth = 1;
  bool selectionFullyContained = false;

  // cursors
  String hoverCursor = 'move';
  String moveCursor = 'move';
  String defaultCursor = 'default';
  String freeDrawingCursor = 'crosshair';
  String notAllowedCursor = 'not-allowed';

  String containerClass = 'canvas-container';

  // target find config
  bool perPixelTargetFind = false;
  double targetFindTolerance = 0;
  bool skipTargetFind = false;

  /// When true, mouse events on canvas (mousedown/mousemove/mouseup) result in free drawing.
  /// After mousedown, mousemove creates a shape,
  /// and then mouseup finalizes it and adds an instance of `fabric.Path` onto canvas.
  /// @see {@link http://fabric5.fabricjs.com/fabric-intro-part-4#free_drawing}
  /// @type Boolean
  bool isDrawingMode = false;

  bool preserveObjectStacking = true;

  // event config
  bool stopContextMenu = true;
  bool fireRightClick = true;
  bool fireMiddleClick = true;

  /// Keep track of the hovered target in the previous event
  /// @type FabricObject | null
  /// @private
  FabricObject? $hoveredTarget;

  /// Keep track of the hovered target in the previous event with the shift key
  /// @type FabricObject | null
  /// @private
  FabricObject? $hoveredActualTarget;

  /// hold the list of nested targets hovered in the previous events
  /// @type FabricObject[]
  /// @private
  List<FabricObject> $hoveredTargets = <FabricObject>[];

  /// hold the list of objects to render
  /// @type FabricObject[]
  /// @private
  List<FabricObject>? $objectsToRender;

  /// hold a reference to a data structure that contains information
  /// on the current on going transform
  /// @type
  /// @private
  Transform? $currentTransform;

  /// hold a reference to a data structure used to track the selection
  /// box on canvas drag
  /// on the current on going transform
  /// x, y, deltaX and deltaY are in scene plane
  /// @type
  /// @private
  TGroupSelector? $groupSelector;

  /// internal flag used to understand if the context top requires a cleanup
  /// in case this is true, the contextTop will be cleared at the next render
  /// @type boolean
  /// @private
  bool contextTopDirty = false;

  /// During a mouse event we may need the pointer multiple times in multiple functions.
  /// _scenePoint holds a reference to the pointer in fabricCanvas/design coordinates that is valid for the event
  /// lifespan. Every fabricJS mouse event create and delete the cache every time
  /// We do this because there are some HTML DOM inspection functions to get the actual pointer coordinates
  /// @type {Point}
  Point? $scenePoint;

  /// During a mouse event we may need the pointer multiple times in multiple functions.
  /// _viewportPoint holds a reference to the pointer in html coordinates that is valid for the event
  /// lifespan. Every fabricJS mouse event create and delete the cache every time
  /// We do this because there are some HTML DOM inspection functions to get the actual pointer coordinates
  /// @type {Point}
  Point? $viewportPoint;

  /// Holds the informations we cache during an event lifespan
  /// This data is needed many times during an event and we want to avoid to recalculate it
  /// multuple times.
  FullTargetsInfoWithContainer? $targetInfo;

  static Map<String, dynamic> ownDefaults = canvasDefaults;

  @override
  Map<String, dynamic> get constructorOwnDefaults =>
      SelectableCanvas.ownDefaults;

  static Map<String, dynamic> getDefaults() {
    return <String, dynamic>{
      ...StaticCanvas.getDefaults(),
      ...SelectableCanvas.ownDefaults,
    };
  }

  @override
  Map<String, dynamic> constructorGetDefaults() =>
      SelectableCanvas.getDefaults();

  @override
  SelectableCanvas constructorCreate([
    Object? el,
    Map<String, dynamic>? options,
  ]) =>
      SelectableCanvas(el, options);

  SelectableCanvas([super.el, super.options]);

  @override
  CanvasDOMManager get elements => super.elements as CanvasDOMManager;

  web.HTMLCanvasElement get upperCanvasEl => elements.$upper!.el;

  web.CanvasRenderingContext2D get contextTop => elements.$upper!.ctx!;

  web.HTMLDivElement get wrapperEl => elements.container;

  web.HTMLCanvasElement? pixelFindCanvasEl;
  web.CanvasRenderingContext2D? pixelFindContext;

  bool $isCurrentlyDrawing = false;
  BaseBrush? freeDrawingBrush;
  FabricObject? $activeObject;

  @override
  void initElements([Object? el]) {
    elements = CanvasDOMManager(el, {
      'allowTouchScrolling': allowTouchScrolling,
      'containerClass': containerClass,
    });
    $createCacheCanvas();
  }

  // ---------------------------------------------------------------------------
  // dynamic properties

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'uniformScaling':
        return uniformScaling;
      case 'uniScaleKey':
        return uniScaleKey;
      case 'centeredScaling':
        return centeredScaling;
      case 'centeredRotation':
        return centeredRotation;
      case 'centeredKey':
        return centeredKey;
      case 'altActionKey':
        return altActionKey;
      case 'selection':
        return selection;
      case 'selectionKey':
        return selectionKey;
      case 'altSelectionKey':
        return altSelectionKey;
      case 'selectionColor':
        return selectionColor;
      case 'selectionDashArray':
        return selectionDashArray;
      case 'selectionBorderColor':
        return selectionBorderColor;
      case 'selectionLineWidth':
        return selectionLineWidth;
      case 'selectionFullyContained':
        return selectionFullyContained;
      case 'hoverCursor':
        return hoverCursor;
      case 'moveCursor':
        return moveCursor;
      case 'defaultCursor':
        return defaultCursor;
      case 'freeDrawingCursor':
        return freeDrawingCursor;
      case 'notAllowedCursor':
        return notAllowedCursor;
      case 'containerClass':
        return containerClass;
      case 'perPixelTargetFind':
        return perPixelTargetFind;
      case 'targetFindTolerance':
        return targetFindTolerance;
      case 'skipTargetFind':
        return skipTargetFind;
      case 'isDrawingMode':
        return isDrawingMode;
      case 'preserveObjectStacking':
        return preserveObjectStacking;
      case 'stopContextMenu':
        return stopContextMenu;
      case 'fireRightClick':
        return fireRightClick;
      case 'fireMiddleClick':
        return fireMiddleClick;
      case '_hoveredTarget':
        return $hoveredTarget;
      case '_hoveredActualTarget':
        return $hoveredActualTarget;
      case '_hoveredTargets':
        return $hoveredTargets;
      case '_objectsToRender':
        return $objectsToRender;
      case '_currentTransform':
        return $currentTransform;
      case '_groupSelector':
        return $groupSelector;
      case 'contextTopDirty':
        return contextTopDirty;
      case '_scenePoint':
        return $scenePoint;
      case '_viewportPoint':
        return $viewportPoint;
      case '_targetInfo':
        return $targetInfo;
      case 'upperCanvasEl':
        return elements.$upper?.el;
      case 'contextTop':
        return elements.$upper?.ctx;
      case 'wrapperEl':
        return elements.$container;
      case 'pixelFindCanvasEl':
        return pixelFindCanvasEl;
      case 'pixelFindContext':
        return pixelFindContext;
      case '_isCurrentlyDrawing':
        return $isCurrentlyDrawing;
      case 'freeDrawingBrush':
        return freeDrawingBrush;
      case '_activeObject':
        return $activeObject;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'uniformScaling':
        uniformScaling = value == true;
        break;
      case 'uniScaleKey':
        uniScaleKey = value as String?;
        break;
      case 'centeredScaling':
        centeredScaling = value == true;
        break;
      case 'centeredRotation':
        centeredRotation = value == true;
        break;
      case 'centeredKey':
        centeredKey = value as String?;
        break;
      case 'altActionKey':
        altActionKey = value as String?;
        break;
      case 'selection':
        selection = value == true;
        break;
      case 'selectionKey':
        selectionKey =
            value is List ? value.map((e) => e as String).toList() : value;
        break;
      case 'altSelectionKey':
        altSelectionKey = value as String?;
        break;
      case 'selectionColor':
        selectionColor = (value as String?) ?? '';
        break;
      case 'selectionDashArray':
        selectionDashArray = toDoubleList(value);
        break;
      case 'selectionBorderColor':
        selectionBorderColor = (value as String?) ?? '';
        break;
      case 'selectionLineWidth':
        selectionLineWidth = toDouble(value);
        break;
      case 'selectionFullyContained':
        selectionFullyContained = value == true;
        break;
      case 'hoverCursor':
        hoverCursor = (value as String?) ?? '';
        break;
      case 'moveCursor':
        moveCursor = (value as String?) ?? '';
        break;
      case 'defaultCursor':
        defaultCursor = (value as String?) ?? '';
        break;
      case 'freeDrawingCursor':
        freeDrawingCursor = (value as String?) ?? '';
        break;
      case 'notAllowedCursor':
        notAllowedCursor = (value as String?) ?? '';
        break;
      case 'containerClass':
        containerClass = (value as String?) ?? '';
        break;
      case 'perPixelTargetFind':
        perPixelTargetFind = value == true;
        break;
      case 'targetFindTolerance':
        targetFindTolerance = toDouble(value);
        break;
      case 'skipTargetFind':
        skipTargetFind = value == true;
        break;
      case 'isDrawingMode':
        isDrawingMode = value == true;
        break;
      case 'preserveObjectStacking':
        preserveObjectStacking = value == true;
        break;
      case 'stopContextMenu':
        stopContextMenu = value == true;
        break;
      case 'fireRightClick':
        fireRightClick = value == true;
        break;
      case 'fireMiddleClick':
        fireMiddleClick = value == true;
        break;
      case '_hoveredTarget':
        $hoveredTarget = value as FabricObject?;
        break;
      case '_hoveredActualTarget':
        $hoveredActualTarget = value as FabricObject?;
        break;
      case '_hoveredTargets':
        $hoveredTargets =
            (value as List?)?.cast<FabricObject>().toList() ?? <FabricObject>[];
        break;
      case '_objectsToRender':
        $objectsToRender = (value as List?)?.cast<FabricObject>().toList();
        break;
      case '_currentTransform':
        $currentTransform = value as Transform?;
        break;
      case '_groupSelector':
        $groupSelector = value as TGroupSelector?;
        break;
      case 'contextTopDirty':
        contextTopDirty = value == true;
        break;
      case '_scenePoint':
        $scenePoint = value as Point?;
        break;
      case '_viewportPoint':
        $viewportPoint = value as Point?;
        break;
      case '_targetInfo':
        $targetInfo = value as FullTargetsInfoWithContainer?;
        break;
      case 'pixelFindCanvasEl':
        pixelFindCanvasEl = value as web.HTMLCanvasElement?;
        break;
      case 'pixelFindContext':
        pixelFindContext = value as web.CanvasRenderingContext2D?;
        break;
      case '_isCurrentlyDrawing':
        $isCurrentlyDrawing = value == true;
        break;
      case 'freeDrawingBrush':
        freeDrawingBrush = value as BaseBrush?;
        break;
      case '_activeObject':
        $activeObject = value as FabricObject?;
        break;
      default:
        super.setProperty(key, value);
    }
  }

  @override
  bool hasProperty(String key) {
    switch (key) {
      case 'uniformScaling':
      case 'uniScaleKey':
      case 'centeredScaling':
      case 'centeredRotation':
      case 'centeredKey':
      case 'altActionKey':
      case 'selection':
      case 'selectionKey':
      case 'selectionColor':
      case 'selectionDashArray':
      case 'selectionBorderColor':
      case 'selectionLineWidth':
      case 'selectionFullyContained':
      case 'hoverCursor':
      case 'moveCursor':
      case 'defaultCursor':
      case 'freeDrawingCursor':
      case 'notAllowedCursor':
      case 'containerClass':
      case 'perPixelTargetFind':
      case 'targetFindTolerance':
      case 'skipTargetFind':
      case 'preserveObjectStacking':
      case 'stopContextMenu':
      case 'fireRightClick':
      case 'fireMiddleClick':
      case '_hoveredTargets':
      case '_currentTransform':
      case '_groupSelector':
      case 'contextTopDirty':
      case 'upperCanvasEl':
      case 'contextTop':
      case 'wrapperEl':
        return true;
      case 'altSelectionKey':
      case 'isDrawingMode':
      case '_hoveredTarget':
      case '_hoveredActualTarget':
      case '_objectsToRender':
      case '_scenePoint':
      case '_viewportPoint':
      case '_targetInfo':
      case 'pixelFindCanvasEl':
      case 'pixelFindContext':
      case 'freeDrawingBrush':
      case '_activeObject':
        return getProperty(key) != null;
      default:
        return super.hasProperty(key);
    }
  }

  /// @private
  /// @param {FabricObject} obj Object that was added
  @override
  void $onObjectAdded(FabricObject obj) {
    $objectsToRender = null;
    super.$onObjectAdded(obj);
  }

  /// @private
  /// @param {FabricObject} obj Object that was removed
  @override
  void $onObjectRemoved(FabricObject obj) {
    $objectsToRender = null;
    // removing active object should fire "selection:cleared" events
    if (identical(obj, $activeObject)) {
      fire('before:selection:cleared', {
        'deselected': <FabricObject>[obj],
      });
      $discardActiveObject();
      fire('selection:cleared', {
        'deselected': <FabricObject>[obj],
      });
      obj.fire('deselected', {
        'target': obj,
      });
    }
    if (identical(obj, $hoveredTarget)) {
      $hoveredTarget = null;
      $hoveredTargets = <FabricObject>[];
    }
    super.$onObjectRemoved(obj);
  }

  @override
  void $onStackOrderChanged([FabricObject? object]) {
    $objectsToRender = null;
    super.$onStackOrderChanged(object);
  }

  /// Divides objects in two groups, one to render immediately
  /// and one to render as activeGroup.
  /// @return {Array} objects to render immediately and pushes the other in the activeGroup.
  List<FabricObject> $chooseObjectsToRender() {
    final activeObject = $activeObject;
    return !preserveObjectStacking && activeObject != null
        ? ($objects
            .where((object) =>
                object.group == null && !identical(object, activeObject))
            .toList()
          ..add(activeObject))
        : $objects;
  }

  /// Renders both the top canvas and the secondary container canvas.
  @override
  void renderAll() {
    cancelRequestedRender();
    if (destroyed) {
      return;
    }
    if (contextTopDirty && $groupSelector == null && !isDrawingMode) {
      clearContext(contextTop);
      contextTopDirty = false;
    }
    if (hasLostContext) {
      renderTopLayer(contextTop);
      hasLostContext = false;
    }
    $objectsToRender ??= $chooseObjectsToRender();
    renderCanvas(getContext(), $objectsToRender!);
  }

  /// text selection is rendered by the active text instance during the rendering cycle
  void renderTopLayer(web.CanvasRenderingContext2D ctx) {
    ctx.save();
    if (isDrawingMode && $isCurrentlyDrawing) {
      freeDrawingBrush?.$render();
      contextTopDirty = true;
    }
    // we render the top context - last object
    if (selection && $groupSelector != null) {
      $drawSelection(ctx);
      contextTopDirty = true;
    }
    ctx.restore();
  }

  /// Method to render only the top canvas.
  /// Also used to render the group selection box.
  /// Does not render text selection.
  void renderTop() {
    final ctx = contextTop;
    clearContext(ctx);
    renderTopLayer(ctx);
    // todo: how do i know if the after:render is for the top or normal contex?
    fire('after:render', {'ctx': ctx});
  }

  /// Set the canvas tolerance value for pixel taret find.
  /// Use only integer numbers.
  /// @private
  void setTargetFindTolerance(num value) {
    // JS Math.round
    value = (value + 0.5).floorToDouble();
    targetFindTolerance = value.toDouble();
    final retina = getRetinaScaling();
    final size = ((value * 2 + 1) * retina).ceil();
    pixelFindCanvasEl!.width = size;
    pixelFindCanvasEl!.height = size;
    pixelFindContext!.scale(retina, retina);
  }

  /// Returns true if object is transparent at a certain location
  /// Clarification: this is `is target transparent at location X or are controls there`
  /// @TODO this seems dumb that we treat controls with transparency. we can find controls
  /// programmatically without painting them, the cache canvas optimization is always valid
  /// @param {FabricObject} target Object to check
  /// @param {Number} x Left coordinate in viewport space
  /// @param {Number} y Top coordinate in viewport space
  /// @return {Boolean}
  bool isTargetTransparent(FabricObject target, double x, double y) {
    final tolerance = targetFindTolerance;
    final ctx = pixelFindContext!;
    clearContext(ctx);
    ctx.save();
    ctx.translate(-x + tolerance, -y + tolerance);
    final v = viewportTransform;
    ctx.transform(v[0], v[1], v[2], v[3], v[4], v[5]);
    final selectionBgc = target.selectionBackgroundColor;
    target.selectionBackgroundColor = '';
    target.render(ctx);
    target.selectionBackgroundColor = selectionBgc;
    ctx.restore();
    // our canvas is square, and made around tolerance.
    // so tolerance in this case also represent the center of the canvas.
    final enhancedTolerance =
        (tolerance * getRetinaScaling() + 0.5).floor(); // JS Math.round
    return isTransparent(
      ctx,
      enhancedTolerance,
      enhancedTolerance,
      enhancedTolerance,
    );
  }

  /// takes an event and determines if selection key has been pressed
  /// @private
  /// @param {TPointerEvent} e Event object
  bool $isSelectionKeyPressed(TPointerEvent e) {
    final sKey = selectionKey;
    if (sKey == null || (sKey is String && sKey.isEmpty)) {
      return false;
    }
    if (sKey is List) {
      return sKey.any(
          (key) => key is String && key.isNotEmpty && readModifierKey(e, key));
    } else {
      return readModifierKey(e, sKey as String);
    }
  }

  /// @private
  /// @param {TPointerEvent} e Event object
  /// @param {FabricObject} target
  bool $shouldClearSelection(TPointerEvent e, [FabricObject? target]) {
    final activeObjects = getActiveObjects(), activeObject = $activeObject;

    return target == null ||
        (activeObject != null &&
            activeObjects.length > 1 &&
            !activeObjects.contains(target) &&
            !identical(activeObject, target) &&
            !$isSelectionKeyPressed(e)) ||
        (!target.evented) ||
        (!target.selectable &&
            activeObject != null &&
            !identical(activeObject, target));
  }

  /// This method will take in consideration a modifier key pressed and the control we are
  /// about to drag, and try to guess the anchor point ( origin ) of the transormation.
  /// This should be really in the realm of controls, and we should remove specific code for legacy
  /// embedded actions.
  /// @TODO this probably deserve discussion/rediscovery and change/refactor
  /// @private
  /// @deprecated
  /// @param {FabricObject} target
  /// @param {string} action
  /// @param {boolean} altKey
  /// @returns {boolean} true if the transformation should be centered
  bool? $shouldCenterTransform(
    FabricObject? target,
    String action,
    bool modifierKeyPressed,
  ) {
    if (target == null) {
      return null;
    }

    bool? centerTransform;

    if (action == SCALE ||
        action == SCALE_X ||
        action == SCALE_Y ||
        action == RESIZING) {
      centerTransform = centeredScaling || target.centeredScaling;
    } else if (action == ROTATE) {
      centerTransform = centeredRotation || target.centeredRotation;
    }

    return centerTransform == true ? !modifierKeyPressed : modifierKeyPressed;
  }

  /// Given the control clicked, determine the origin of the transform.
  /// This is bad because controls can totally have custom names
  /// should disappear before release 4.0
  /// Fabric 7.1, jan 2026 we are still using this.
  /// Needs to go.
  /// @private
  /// @deprecated
  ({TOriginX x, TOriginY y}) $getOriginFromCorner(
    FabricObject target,
    String controlName,
  ) {
    TOriginX x;
    TOriginY y;
    if (controlName.isNotEmpty) {
      final anchor = target.controls[controlName]!.getTransformAnchorPoint();
      x = anchor.x;
      y = anchor.y;
    } else {
      x = target.originX;
      y = target.originY;
    }

    if (controlName.isEmpty) {
      return (x: x, y: y);
    }

    // this part down here is deprecated.
    // It is left to do not change the standard behavior in the middle of a major version
    // but when possible `getTransformAnchorPoint` will be the only source of truth
    // is a left control ?
    if (['ml', 'tl', 'bl'].contains(controlName)) {
      x = RIGHT;
      // is a right control ?
    } else if (['mr', 'tr', 'br'].contains(controlName)) {
      x = LEFT;
    }
    // is a top control ?
    if (['tl', 'mt', 'tr'].contains(controlName)) {
      y = BOTTOM;
      // is a bottom control ?
    } else if (['bl', 'mb', 'br'].contains(controlName)) {
      y = TOP;
    }
    return (x: x, y: y);
  }

  /// @private
  /// @param {Event} e Event object
  /// @param {FabricObject} target
  /// @param {boolean} [alreadySelected] pass true to setup the active control
  void $setupCurrentTransform(
    TPointerEvent e,
    FabricObject target,
    bool alreadySelected,
  ) {
    final group = target.group;
    final pointer = group != null
        ? // transform pointer to target's containing coordinate plane
        sendPointToPlane(
            getScenePoint(e),
            null,
            group.calcTransformMatrix(),
          )
        : getScenePoint(e);
    final activeControl = target.getActiveControl();
    final String corner = activeControl?.key ?? '';
    final control = activeControl?.control;
    final TransformActionHandler? actionHandler =
        alreadySelected && control != null
            ? control.getActionHandler(e, target, control)
            : dragHandler;
    final action = getActionFromCorner(alreadySelected, corner, e, target);
    final altKey = readModifierKey(e, centeredKey);
    final ({TOriginX x, TOriginY y}) origin =
        $shouldCenterTransform(target, action, altKey) == true
            ? (x: CENTER, y: CENTER)
            : $getOriginFromCorner(target, corner);
    final scaleX = target.scaleX,
        scaleY = target.scaleY,
        skewX = target.skewX,
        skewY = target.skewY,
        left = target.left,
        top = target.top,
        angle = target.angle,
        width = target.width,
        height = target.height,
        cropX = toDoubleOrNull(target.getProperty('cropX')),
        cropY = toDoubleOrNull(target.getProperty('cropY'));
    /**
     * relative to target's containing coordinate plane
     * both agree on every point
     **/
    final transform = Transform(
      target: target,
      action: action,
      actionHandler: actionHandler,
      actionPerformed: false,
      corner: corner,
      scaleX: scaleX,
      scaleY: scaleY,
      skewX: skewX,
      skewY: skewY,
      offsetX: pointer.x - left,
      offsetY: pointer.y - top,
      originX: origin.x,
      originY: origin.y,
      ex: pointer.x,
      ey: pointer.y,
      lastX: pointer.x,
      lastY: pointer.y,
      theta: degreesToRadians(angle),
      width: width,
      height: height,
      shiftKey: readModifierKey(e, 'shiftKey'),
      altKey: altKey,
      original: TransformOriginal.fromMap(
        saveObjectTransform(target),
        originX: origin.x,
        originY: origin.y,
        cropX: cropX,
        cropY: cropY,
      ),
    );

    $currentTransform = transform;

    fire('before:transform', {
      'e': e,
      'transform': transform,
    });
  }

  /// Set the cursor type of the canvas element
  /// @param {String} value Cursor type of the canvas element.
  /// @see http://www.w3.org/TR/css3-ui/#cursor
  void setCursor(String value) {
    upperCanvasEl.style.cursor = value;
  }

  /// @private
  /// @param {CanvasRenderingContext2D} ctx to draw the selection on
  void $drawSelection(web.CanvasRenderingContext2D ctx) {
    final groupSelector = $groupSelector!;
    final x = groupSelector.x,
        y = groupSelector.y,
        deltaX = groupSelector.deltaX,
        deltaY = groupSelector.deltaY,
        start = Point(x, y).transform(viewportTransform),
        extent = Point(x + deltaX, y + deltaY).transform(viewportTransform),
        strokeOffset = selectionLineWidth / 2;
    var minX = math.min(start.x, extent.x),
        minY = math.min(start.y, extent.y),
        maxX = math.max(start.x, extent.x),
        maxY = math.max(start.y, extent.y);
    final width = maxX - minX, height = maxY - minY;

    if (selectionColor.isNotEmpty) {
      ctx.fillStyle = selectionColor.toJS;
      ctx.fillRect(minX, minY, width, height);
    }

    if (selectionLineWidth == 0 ||
        selectionLineWidth.isNaN ||
        selectionBorderColor.isEmpty ||
        // the border is drawn inside the box, skip it when it doesn't fit
        width < selectionLineWidth ||
        height < selectionLineWidth) {
      return;
    }
    ctx.lineWidth = selectionLineWidth;
    ctx.strokeStyle = selectionBorderColor.toJS;

    minX += strokeOffset;
    minY += strokeOffset;
    maxX -= strokeOffset;
    maxY -= strokeOffset;
    // selection border
    ctx.setLineDash(selectionDashArray.map((e) => e.toJS).toList().toJS);
    ctx.strokeRect(minX, minY, maxX - minX, maxY - minY);
  }

  /// This function is in charge of deciding which is the object that is the current target of an interaction event.
  /// For interaction event we mean a pointer related action on the canvas.
  /// Which is the
  /// 11/09/2018 TODO: would be cool if findTarget could discern between being a full target
  /// or the outside part of the corner.
  /// @param {Event} e mouse event
  /// @return {TargetsInfoWithContainer} the target found
  FullTargetsInfoWithContainer findTarget(TPointerEvent e) {
    // this._targetInfo is cached by _cacheTransformEventData
    // and destroyed by _resetTransformEventData
    final cached = $targetInfo;
    if (cached != null) {
      return cached;
    }

    if (skipTargetFind) {
      return FullTargetsInfoWithContainer(
        subTargets: <FabricObject>[],
        currentSubTargets: <FabricObject>[],
      );
    }

    final pointer = getScenePoint(e),
        activeObject = $activeObject,
        aObjects = getActiveObjects(),
        // searching a target in all possible objects means also avoiding the Active selection and check if
        // you are over a target that  is behind the active selection.
        targetInfo = searchPossibleTargets($objects, pointer);

    final currentSubTargets = targetInfo.subTargets,
        currentContainer = targetInfo.container,
        currentTarget = targetInfo.target;

    // fullTargetInfo is just a duplicated standard target that is good for the case of no active selection or no activeObject
    // we prefer presenting the data twice rather than trying to understand in the code when the data will be available or not.
    final fullTargetInfo = FullTargetsInfoWithContainer.from(
      targetInfo,
      currentSubTargets: currentSubTargets,
      currentContainer: currentContainer,
      currentTarget: currentTarget,
    );

    // simplest case no active object, return a new target
    if (activeObject == null) {
      return fullTargetInfo;
    }

    // check pointer is over active selection and possibly perform `subTargetCheck`
    final activeObjectTargetInfo = FullTargetsInfoWithContainer.from(
      searchPossibleTargets(<FabricObject>[activeObject], pointer),
      currentSubTargets: currentSubTargets,
      currentContainer: currentContainer,
      currentTarget: currentTarget,
    );

    final activeObjectControl = activeObject.findControl(
      getViewportPoint(e),
      isTouchEvent(e),
    );

    // we are clicking exactly the control of an active object, shortcut to that object.
    if (activeObjectControl != null) {
      return activeObjectTargetInfo.copy()
        // we override target in case we are in the outside part of the corner.
        ..target = activeObject;
    }

    // in case we are over the active object
    if (activeObjectTargetInfo.target != null) {
      if (aObjects.length > 1) {
        // in case of active selection and target hit over the activeSelection, currentTarget could contain
        // the target below the active selection or in general the target that would be hit by the multi selection targeting.
        // TODO Verify if we need to override target with container
        return activeObjectTargetInfo;
      }
      // from here onward not an active selection, just an activeOject that maybe is a group

      // preserveObjectStacking is false, so activeObject is drawn on top, just return activeObject
      if (!preserveObjectStacking) {
        // TODO Verify if we need to override target with container
        return activeObjectTargetInfo;
      }

      // In case we are in preserveObjectStacking ( selection in stack )
      // there is the possibility to force with `altSelectionKey` to return the activeObject
      // from any point in the stack, even if we have another object completely on top of it.
      if (preserveObjectStacking && readModifierKey(e, altSelectionKey)) {
        // TODO Verify if we need to override target with container
        return activeObjectTargetInfo;
      }
    }

    // we have an active object, but we ruled out it being our target in any way.
    return fullTargetInfo;
  }

  /// Checks if the point is inside the object selection area including padding
  /// @param {FabricObject} obj Object to test against
  /// @param {Object} [pointer] point in scene coordinates
  /// @return {Boolean} true if point is contained within an area of given object
  /// @private
  bool $pointIsInObjectSelectionArea(FabricObject obj, Point point) {
    // getCoords will already take care of group de-nesting
    var coords = obj.getCoords();
    final viewportZoom = getZoom();
    final padding = obj.padding / viewportZoom;
    if (padding != 0 && !padding.isNaN) {
      final tl = coords[0], tr = coords[1], br = coords[2], bl = coords[3];
      // what is the angle of the object?
      // we could use getTotalAngle, but is way easier to look at it
      // from how coords are oriented, since if something went wrong
      // at least we are consistent.
      final angleRadians = math.atan2(tr.y - tl.y, tr.x - tl.x),
          cosP = cos(angleRadians) * padding,
          sinP = sin(angleRadians) * padding,
          cosPSinP = cosP + sinP,
          cosPMinusSinP = cosP - sinP;

      coords = <Point>[
        Point(tl.x - cosPMinusSinP, tl.y - cosPSinP),
        Point(tr.x + cosPSinP, tr.y - cosPMinusSinP),
        Point(br.x + cosPMinusSinP, br.y + cosPSinP),
        Point(bl.x - cosPSinP, bl.y + cosPMinusSinP),
      ];
      // in case of padding we calculate the new coords on the fly.
      // otherwise we have to maintain 2 sets of coordinates for everything.
      // we can reiterate on storing them.
      // if this is slow, for now the semplification is large and doesn't impact
      // rendering.
      // the idea behind this is that outside target check we don't need ot know
      // where those coords are
    }
    return Intersection.isPointInPolygon(point, coords);
  }

  /// Checks point is inside the object selection condition. Either area with padding
  /// or over pixels if perPixelTargetFind is enabled
  /// @param {FabricObject} obj Object to test against
  /// @param {Point} pointer point from scene.
  /// @return {Boolean} true if point is contained within an area of given object
  /// @private
  bool $checkTarget(FabricObject? obj, Point pointer) {
    if (obj != null &&
        obj.visible &&
        obj.evented &&
        $pointIsInObjectSelectionArea(obj, pointer)) {
      if ((perPixelTargetFind || obj.perPixelTargetFind) &&
          // TS `!(obj as unknown as IText).isEditing` (duck typed).
          obj.getProperty('isEditing') != true) {
        final viewportPoint = pointer.transform(viewportTransform);
        if (!isTargetTransparent(obj, viewportPoint.x, viewportPoint.y)) {
          return true;
        }
      } else {
        return true;
      }
    }
    return false;
  }

  /// Given an array of objects search possible targets under the pointer position
  /// Returns an
  /// @param {Array} objects objects array to look into
  /// @param {Object} pointer x,y object of point of scene coordinates we want to check.
  /// @param {Object} subTargets If passed, subtargets will be collected inside the array
  /// @return {TargetsInfo} **top most object from given `objects`** that contains pointer
  /// @private
  TargetsInfoWithContainer $searchPossibleTargets(
    List<FabricObject> objects,
    Point pointer,
    List<FabricObject> subTargets,
  ) {
    var i = objects.length;
    // Do not check for currently grouped objects, since we check the parent group itself.
    // until we call this function specifically to search inside the activeGroup
    while (i-- > 0) {
      final target = objects[i];
      if ($checkTarget(target, pointer)) {
        if (isCollection(target) && _subTargetCheck(target)) {
          final subTarget = $searchPossibleTargets(
            (target as Collection).$objects,
            pointer,
            subTargets,
          ).target;
          if (subTarget != null) {
            subTargets.add(subTarget);
          }
        }
        return TargetsInfoWithContainer(
          target: target,
          subTargets: subTargets,
        );
      }
    }
    return TargetsInfoWithContainer(
      subTargets: <FabricObject>[],
    );
  }

  /// Search inside an objects array the fiurst object that contains pointer
  /// Collect subTargets of that object inside the subTargets array passed as parameter
  /// @param {FabricObject[]} objects objects array to look into
  /// @param {Point} pointer coordinates from viewport to check.
  /// @return {FabricObject} **top most object on screen** that contains pointer
  TargetsInfoWithContainer searchPossibleTargets(
    List<FabricObject> objects,
    Point pointer,
  ) {
    final targetInfo = $searchPossibleTargets(
      objects,
      pointer,
      <FabricObject>[],
    );

    // outermost target is the container.
    targetInfo.container = targetInfo.target;
    final container = targetInfo.container, subTargets = targetInfo.subTargets;

    if (container != null &&
        isCollection(container) &&
        _interactive(container) &&
        subTargets.isNotEmpty) {
      /** subTargets[0] is the innermost nested target, but it could be inside non interactive groups
       * and so not a possible selection target.
       * We loop the array from the end that is outermost innertarget.
       */
      for (var i = subTargets.length - 1; i > 0; i--) {
        final t = subTargets[i];
        if (!(isCollection(t) && _interactive(t))) {
          // one of the subtargets was not interactive. that is the last subtarget we can return.
          // we can't dig more deep;
          targetInfo.target = t;
          return targetInfo;
        }
      }
      targetInfo.target = subTargets[0];
      return targetInfo;
    }

    return targetInfo;
  }

  /// `(target as Group).subTargetCheck`
  static bool _subTargetCheck(FabricObject target) =>
      target.getProperty('subTargetCheck') == true;

  /// `(target as Group).interactive`
  static bool _interactive(FabricObject target) =>
      target.getProperty('interactive') == true;

  /// @returns point existing in the same plane as the {@link HTMLCanvasElement},
  /// `(0, 0)` being the top left corner of the {@link HTMLCanvasElement}.
  /// This means that changes to the {@link viewportTransform} do not change the values of the point
  /// and it remains unchanged from the viewer's perspective.
  ///
  /// @example
  /// const scenePoint = sendPointToPlane(
  ///  this.getViewportPoint(e),
  ///  undefined,
  ///  canvas.viewportTransform
  /// );
  ///
  Point getViewportPoint(TPointerEvent e) {
    final cached = $viewportPoint;
    if (cached != null) {
      return cached;
    }
    return $getPointerImpl(e, true);
  }

  /// @returns point existing in the scene (the same plane as the plane {@link FabricObject#getCenterPoint} exists in).
  /// This means that changes to the {@link viewportTransform} do not change the values of the point,
  /// however, from the viewer's perspective, the point is changed.
  ///
  /// @example
  /// const viewportPoint = sendPointToPlane(
  ///  this.getScenePoint(e),
  ///  canvas.viewportTransform
  /// );
  ///
  Point getScenePoint(TPointerEvent e) {
    final cached = $scenePoint;
    if (cached != null) {
      return cached;
    }
    return $getPointerImpl(e);
  }

  /// Returns pointer relative to canvas.
  ///
  /// Use {@link getViewportPoint} or {@link getScenePoint} instead.
  ///
  /// @param {Event} e
  /// @param {Boolean} [fromViewport] whether to return the point from the viewport or in the scene
  /// @return {Point}
  Point $getPointerImpl(TPointerEvent e, [bool fromViewport = false]) {
    final upperCanvasEl = this.upperCanvasEl,
        bounds = upperCanvasEl.getBoundingClientRect();
    var pointer = getPointer(e);
    double boundsWidth = bounds.width.toDouble(),
        boundsHeight = bounds.height.toDouble();

    if (boundsWidth == 0 ||
        boundsWidth.isNaN ||
        boundsHeight == 0 ||
        boundsHeight.isNaN) {
      // TS: `TOP in bounds && BOTTOM in bounds` (always true for DOMRect)
      boundsHeight = (bounds.top - bounds.bottom).abs().toDouble();
      boundsWidth = (bounds.right - bounds.left).abs().toDouble();
    }

    calcOffset();
    pointer.x = pointer.x - $offset.left;
    pointer.y = pointer.y - $offset.top;
    if (!fromViewport) {
      pointer = sendPointToPlane(pointer, null, viewportTransform);
    }

    final retinaScaling = getRetinaScaling();
    if (retinaScaling != 1) {
      pointer.x /= retinaScaling;
      pointer.y /= retinaScaling;
    }

    // If bounds are not available (i.e. not visible), do not apply scale.
    final cssScale = boundsWidth == 0 || boundsHeight == 0
        ? Point(1, 1)
        : Point(
            upperCanvasEl.width / boundsWidth,
            upperCanvasEl.height / boundsHeight,
          );

    return pointer.multiply(cssScale);
  }

  /// Internal use only
  /// @protected
  @override
  void $setDimensionsImpl(
    CSSDimensions dimensions, [
    TCanvasSizeOptions options = const TCanvasSizeOptions(),
  ]) {
    $resetTransformEventData();
    super.$setDimensionsImpl(dimensions, options);
    if ($isCurrentlyDrawing) {
      freeDrawingBrush?.$setBrushStyles(contextTop);
    }
  }

  /// reset cache form common information needed during event processing
  /// @private
  ///
  /// PORT NOTE: in TS this method is declared in `Canvas` and called here
  /// through `@ts-expect-error`; it is declared here (same body) so that the
  /// call is statically valid. `Canvas` inherits it.
  void $resetTransformEventData() {
    $targetInfo = null;
    $viewportPoint = null;
    $scenePoint = null;
  }

  void $createCacheCanvas() {
    final el = createCanvasElement();
    pixelFindCanvasEl = el;
    pixelFindContext = el.getContext(
      '2d',
      <String, Object?>{'willReadFrequently': true}.jsify(),
    ) as web.CanvasRenderingContext2D;
    setTargetFindTolerance(targetFindTolerance);
  }

  /// Returns context of top canvas where interactions are drawn
  /// @returns {CanvasRenderingContext2D}
  web.CanvasRenderingContext2D getTopContext() {
    return elements.upper.ctx!;
  }

  /// Returns context of canvas where object selection is drawn
  /// @alias
  /// @return {CanvasRenderingContext2D}
  web.CanvasRenderingContext2D getSelectionContext() {
    return elements.upper.ctx!;
  }

  /// Returns &lt;canvas> element on which object selection is drawn
  /// @return {HTMLCanvasElement}
  web.HTMLCanvasElement getSelectionElement() {
    return elements.upper.el;
  }

  /// Returns currently active object
  /// @return {FabricObject | null} active object
  FabricObject? getActiveObject() {
    return $activeObject;
  }

  /// Returns an array with the current selected objects
  /// @return {FabricObject[]} active objects array
  List<FabricObject> getActiveObjects() {
    final active = $activeObject;
    return isActiveSelection(active)
        ? (active as ActiveSelection).getObjects()
        : active != null
            ? <FabricObject>[active]
            : <FabricObject>[];
  }

  /// @private
  /// Compares the old activeObject with the current one and fires correct events
  /// @param {FabricObject[]} oldObjects old activeObject
  /// @param {TPointerEvent} e mouse event triggering the selection events
  void $fireSelectionEvents(List<FabricObject> oldObjects, [TPointerEvent? e]) {
    var somethingChanged = false, invalidate = false;
    final objects = getActiveObjects(),
        added = <FabricObject>[],
        removed = <FabricObject>[];

    for (final target in oldObjects) {
      if (!objects.contains(target)) {
        somethingChanged = true;
        target.fire('deselected', {
          'e': e,
          'target': target,
        });
        removed.add(target);
      }
    }

    for (final target in objects) {
      if (!oldObjects.contains(target)) {
        somethingChanged = true;
        target.fire('selected', {
          'e': e,
          'target': target,
        });
        added.add(target);
      }
    }

    if (oldObjects.isNotEmpty && objects.isNotEmpty) {
      invalidate = true;
      if (somethingChanged) {
        fire('selection:updated', {
          'e': e,
          'selected': added,
          'deselected': removed,
        });
      }
    } else if (objects.isNotEmpty) {
      invalidate = true;
      fire('selection:created', {
        'e': e,
        'selected': added,
      });
    } else if (oldObjects.isNotEmpty) {
      invalidate = true;
      fire('selection:cleared', {
        'e': e,
        'deselected': removed,
      });
    }
    if (invalidate) {
      $objectsToRender = null;
    }
  }

  /// Sets given object as the only active object on canvas
  /// @param {FabricObject} object Object to set as an active one
  /// @param {TPointerEvent} [e] Event (passed along when firing "object:selected")
  /// @return {Boolean} true if the object has been selected
  bool setActiveObject(FabricObject object, [TPointerEvent? e]) {
    // we can't inline this, since _setActiveObject will change what getActiveObjects returns
    final currentActives = getActiveObjects();
    final selected = $setActiveObject(object, e);
    $fireSelectionEvents(currentActives, e);
    return selected;
  }

  /// This is supposed to be equivalent to setActiveObject but without firing
  /// any event. There is commitment to have this stay this way.
  /// This is the functional part of setActiveObject.
  /// @param {Object} object to set as active
  /// @param {Event} [e] Event (passed along when firing "object:selected")
  /// @return {Boolean} true if the object has been selected
  bool $setActiveObject(FabricObject object, [TPointerEvent? e]) {
    final prevActiveObject = $activeObject;
    if (identical(prevActiveObject, object)) {
      return false;
    }
    // after calling this._discardActiveObject, this,_activeObject could be undefined
    if (!$discardActiveObject(e, object) && $activeObject != null) {
      // refused to deselect
      return false;
    }
    if (object.onSelect({'e': e})) {
      return false;
    }

    $activeObject = object;

    if (isActiveSelection(object) && !identical(prevActiveObject, object)) {
      object.set('canvas', this);
    }
    object.setCoords();

    return true;
  }

  /// This is supposed to be equivalent to discardActiveObject but without firing
  /// any selection events ( can still fire object transformation events ). There is commitment to have this stay this way.
  /// This is the functional part of discardActiveObject.
  /// @param {Event} [e] Event (passed along when firing "object:deselected")
  /// @param {Object} object the next object to set as active, reason why we are discarding this
  /// @return {Boolean} true if the active object has been discarded
  bool $discardActiveObject([TPointerEvent? e, FabricObject? object]) {
    final obj = $activeObject;
    if (obj != null) {
      // onDeselect return TRUE to cancel selection;
      if (obj.onDeselect({'e': e, 'object': object})) {
        return false;
      }
      final currentTransform = $currentTransform;
      if (currentTransform != null && identical(currentTransform.target, obj)) {
        endCurrentTransform(e);
      }
      if (isActiveSelection(obj) && identical(obj, $hoveredTarget)) {
        $hoveredTarget = null;
      }
      $activeObject = null;
      return true;
    }
    return false;
  }

  /// Discards currently active object and fire events. If the function is called by fabric
  /// as a consequence of a mouse event, the event is passed as a parameter and
  /// sent to the fire function for the custom events. When used as a method the
  /// e param does not have any application.
  /// @param {event} e
  /// @return {Boolean} true if the active object has been discarded
  bool discardActiveObject([TPointerEvent? e]) {
    final currentActives = getActiveObjects(), activeObject = getActiveObject();
    if (currentActives.isNotEmpty) {
      fire('before:selection:cleared', {
        'e': e,
        'deselected': <FabricObject>[activeObject!],
      });
    }
    final discarded = $discardActiveObject(e);
    $fireSelectionEvents(currentActives, e);
    return discarded;
  }

  /// End the current transform.
  /// You don't usually need to call this method unless you are interrupting a user initiated transform
  /// because of some other event ( a press of key combination, or something that block the user UX )
  /// @param {Event} [e] send the mouse event that generate the finalize down, so it can be used in the event
  void endCurrentTransform([TPointerEvent? e]) {
    final transform = $currentTransform;
    $finalizeCurrentTransform(e);
    if (transform != null) {
      // this could probably go inside _finalizeCurrentTransform
      transform.target.isMoving = false;
    }
    $currentTransform = null;
  }

  /// @private
  /// @param {Event} e send the mouse event that generate the finalize down, so it can be used in the event
  void $finalizeCurrentTransform([TPointerEvent? e]) {
    final transform = $currentTransform!,
        target = transform.target,
        options = <String, dynamic>{
          'e': e,
          'target': target,
          'transform': transform,
          'action': transform.action,
        };

    if (target.$scaling == true) {
      target.$scaling = false;
    }

    target.setCoords();

    if (transform.actionPerformed) {
      fire('object:modified', options);
      target.fire(MODIFIED, options);
    }
  }

  /// Sets viewport transformation of this canvas instance
  /// @param {Array} vpt a Canvas 2D API transform matrix
  @override
  void setViewportTransform(TMat2D vpt) {
    super.setViewportTransform(vpt);
    final activeObject = $activeObject;
    if (activeObject != null) {
      activeObject.setCoords();
    }
  }

  /// @override clears active selection ref and interactive canvas elements and contexts
  @override
  void destroy() {
    // dispose of active selection
    final activeObject = $activeObject;
    if (isActiveSelection(activeObject)) {
      (activeObject as ActiveSelection).removeAll();
      activeObject.dispose();
    }

    $activeObject = null;

    super.destroy();

    // free resources

    // pixel find canvas
    pixelFindContext = null;
    pixelFindCanvasEl = null;
  }

  /// Clears all contexts (background, main, top) of an instance
  @override
  void clear() {
    // discard active object and fire events
    discardActiveObject();
    // make sure we clear the active object in case it refused to be discarded
    $activeObject = null;
    clearContext(contextTop);
    super.clear();
  }

  /// Draws objects' controls (borders/controls)
  /// @param {CanvasRenderingContext2D} ctx Context to render controls on
  @override
  void drawControls(web.CanvasRenderingContext2D ctx) {
    final activeObject = $activeObject;

    if (activeObject != null) {
      activeObject.$renderControls(ctx);
    }
  }

  /// @private
  @override
  Map<String, dynamic> $toObject(
    FabricObject instance,
    TValidToObjectMethod methodName,
    List<String>? propertiesToInclude,
  ) {
    // If the object is part of the current selection group, it should
    // be transformed appropriately
    // i.e. it should be serialised as it would appear if the selection group
    // were to be destroyed.
    final originalProperties = $realizeGroupTransformOnObject(instance),
        object = super.$toObject(instance, methodName, propertiesToInclude);
    //Undo the damage we did by changing all of its properties
    instance.set(originalProperties);
    return object;
  }

  /// Realizes an object's group transformation on it
  /// @private
  /// @param {FabricObject} [instance] the object to transform (gets mutated)
  /// @returns the original values of instance which were changed
  Map<String, dynamic> $realizeGroupTransformOnObject(FabricObject instance) {
    final group = instance.group;
    if (group != null &&
        isActiveSelection(group) &&
        identical($activeObject, group)) {
      final layoutProps = <String>[
        'angle',
        'flipX',
        'flipY',
        LEFT,
        SCALE_X,
        SCALE_Y,
        SKEW_X,
        SKEW_Y,
        TOP,
      ];
      final originalValues = pick(instance, layoutProps);
      addTransformToObject(instance, group.calcOwnMatrix());
      return originalValues;
    } else {
      return <String, dynamic>{};
    }
  }

  /// @private
  @override
  void $setSVGObject(
    List<String> markup,
    FabricObject instance, [
    TSVGReviver? reviver,
  ]) {
    // If the object is in a selection group, simulate what would happen to that
    // object when the group is deselected
    final originalProperties = $realizeGroupTransformOnObject(instance);
    super.$setSVGObject(markup, instance, reviver);
    instance.set(originalProperties);
  }
}
