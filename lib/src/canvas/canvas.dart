// Port of fabric.js `src/canvas/Canvas.ts`.

import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:math' as math;

import 'package:web/web.dart' as web;

import '../class_registry.dart';
import '../constants.dart';
import '../event_type_defs.dart';
import '../point.dart';
import '../shapes/active_selection.dart';
import '../shapes/i_text/i_text.dart';
import '../shapes/object/fabric_object.dart';
import '../typedefs.dart';
import '../util/dom_event.dart';
import '../util/dom_misc.dart';
import '../util/misc/plane_change.dart';
import '../util/type_assertions.dart';
import 'selectable_canvas.dart';
import 'text_editing_manager.dart';

/// TS: `const addEventOptions = { passive: false } as EventListenerOptions;`
final web.AddEventListenerOptions _addEventOptions =
    web.AddEventListenerOptions(passive: false);

/// TS: `getEventPoints(canvas, e)` -> `{ viewportPoint, scenePoint }`
Map<String, dynamic> _getEventPoints(Canvas canvas, TPointerEvent e) {
  final viewportPoint = canvas.getViewportPoint(e);
  final scenePoint = canvas.getScenePoint(e);
  return <String, dynamic>{
    'viewportPoint': viewportPoint,
    'scenePoint': scenePoint,
  };
}

/// Signature of the `functor` passed to [Canvas.addOrRemove].
typedef TListenerFunctor = void Function(
  web.EventTarget? el,
  String type,
  JSFunction listener, [
  JSAny? options,
]);

// just to be clear, the utils are now deprecated and those are here exactly as minifier helpers
// because el.addEventListener can't me be minified while a const yes and we use it 47 times in this file.
// few bytes but why give it away.
void _addListener(
  web.EventTarget? el,
  String type,
  JSFunction listener, [
  JSAny? options,
]) {
  if (el == null) return;
  if (options == null) {
    el.addEventListener(type, listener);
  } else {
    el.addEventListener(type, listener, options);
  }
}

void _removeListener(
  web.EventTarget? el,
  String type,
  JSFunction listener, [
  JSAny? options,
]) {
  if (el == null) return;
  if (options == null) {
    el.removeEventListener(type, listener);
  } else {
    el.removeEventListener(type, listener, options);
  }
}

/// TS: `syntheticEventConfig[type]`
class _SyntheticEventConfig {
  const _SyntheticEventConfig({
    required this.in$,
    required this.out,
    required this.targetIn,
    required this.targetOut,
    required this.canvasIn,
    required this.canvasOut,
  });

  final String in$;
  final String out;
  final String targetIn;
  final String targetOut;
  final String canvasIn;
  final String canvasOut;
}

const Map<String, _SyntheticEventConfig> _syntheticEventConfig = {
  'mouse': _SyntheticEventConfig(
    in$: 'over',
    out: 'out',
    targetIn: 'mouseover',
    targetOut: 'mouseout',
    canvasIn: 'mouse:over',
    canvasOut: 'mouse:out',
  ),
  'drag': _SyntheticEventConfig(
    in$: 'enter',
    out: 'leave',
    targetIn: 'dragenter',
    targetOut: 'dragleave',
    canvasIn: 'drag:enter',
    canvasOut: 'drag:leave',
  ),
};

/// Reads a JS property of an event (`(evt as any)[name]`), dartified.
Object? _eventProp(web.Event e, String name) =>
    (e as JSObject).getProperty<JSAny?>(name.toJS)?.dartify();

/// Interactive canvas. See [SelectableCanvas] for the documentation of the
/// fired events.
///
/// Constructor: [el] is the id (`String`) of a canvas element or a
/// `web.HTMLCanvasElement`; [options] is a `Map` of canvas properties
/// (TS `TCanvasOptions`).
class Canvas extends SelectableCanvas {
  /// Contains the id of the touch event that owns the fabric transform
  /// @type Number
  /// @private
  int? mainTouchId;

  bool enablePointerEvents = false;

  /// Holds a reference to a setTimeout timer for event synchronization
  /// @type number
  /// @private
  ///
  /// PORT NOTE: a Dart [Timer] instead of the numeric timeout id.
  Timer? $willAddMouseDown;

  /// Holds a reference to an object on the canvas that is receiving the drag over event.
  /// @type FabricObject
  /// @private
  FabricObject? $draggedoverTarget;

  /// Holds a reference to an object on the canvas from where the drag operation started
  /// @type FabricObject
  /// @private
  FabricObject? $dragSource;

  /// Holds a reference to an object on the canvas that is the current drop target
  /// May differ from {@link _draggedoverTarget}
  /// @todo inspect whether {@link _draggedoverTarget} and {@link _dropTarget} should be merged somehow
  /// @type FabricObject
  /// @private
  FabricObject? $dropTarget;

  /// a boolean that keeps track of the click state during a cycle of mouse down/up.
  /// If a mouse move occurs it becomes false.
  /// Is true by default, turns false on mouse move.
  /// Used to determine if a mouseUp is a click
  bool $isClick = false;

  late final TextEditingManager textEditingManager;

  // bound event handlers (TS: `this[eventHandler] = this[eventHandler].bind(this)`)
  late final JSFunction _jsOnMouseDown =
      ((web.Event e) => $onMouseDown(e)).toJS;
  late final JSFunction _jsOnTouchStart =
      ((web.Event e) => $onTouchStart(e)).toJS;
  late final JSFunction _jsOnMouseMove =
      ((web.Event e) => $onMouseMove(e)).toJS;
  late final JSFunction _jsOnMouseUp = ((web.Event e) => $onMouseUp(e)).toJS;
  late final JSFunction _jsOnTouchEnd = ((web.Event e) => $onTouchEnd(e)).toJS;
  late final JSFunction _jsOnResize = ((web.Event e) => $onResize()).toJS;
  late final JSFunction _jsOnMouseWheel =
      ((web.Event e) => $onMouseWheel(e)).toJS;
  late final JSFunction _jsOnMouseOut = ((web.Event e) => $onMouseOut(e)).toJS;
  late final JSFunction _jsOnMouseEnter =
      ((web.Event e) => $onMouseEnter(e)).toJS;
  late final JSFunction _jsOnContextMenu =
      ((web.Event e) => $onContextMenu(e).toJS).toJS;
  late final JSFunction _jsOnClick = ((web.Event e) => $onClick(e)).toJS;
  late final JSFunction _jsOnDragStart =
      ((web.Event e) => $onDragStart(e as web.DragEvent)).toJS;
  late final JSFunction _jsOnDragEnd =
      ((web.Event e) => $onDragEnd(e as web.DragEvent)).toJS;
  late final JSFunction _jsOnDragProgress =
      ((web.Event e) => $onDragProgress(e as web.DragEvent)).toJS;
  late final JSFunction _jsOnDragOver =
      ((web.Event e) => $onDragOver(e as web.DragEvent)).toJS;
  late final JSFunction _jsOnDragEnter =
      ((web.Event e) => $onDragEnter(e as web.DragEvent)).toJS;
  late final JSFunction _jsOnDragLeave =
      ((web.Event e) => $onDragLeave(e as web.DragEvent)).toJS;
  late final JSFunction _jsOnDrop =
      ((web.Event e) => $onDrop(e as web.DragEvent)).toJS;

  Canvas([super.el, super.options]) {
    // TS: `textEditingManager = new TextEditingManager(this)` (class field,
    // initialized right after `super()`)
    textEditingManager = TextEditingManager(this);
    // register event handlers
    addOrRemove(_addListener);
  }

  @override
  Canvas constructorCreate([Object? el, Map<String, dynamic>? options]) =>
      Canvas(el, options);

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'mainTouchId':
        return mainTouchId;
      case 'enablePointerEvents':
        return enablePointerEvents;
      case '_willAddMouseDown':
        return $willAddMouseDown;
      case '_draggedoverTarget':
        return $draggedoverTarget;
      case '_dragSource':
        return $dragSource;
      case '_dropTarget':
        return $dropTarget;
      case '_isClick':
        return $isClick;
      case 'textEditingManager':
        return textEditingManager;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'mainTouchId':
        mainTouchId = (value as num?)?.toInt();
        break;
      case 'enablePointerEvents':
        enablePointerEvents = value == true;
        break;
      case '_willAddMouseDown':
        $willAddMouseDown = value as Timer?;
        break;
      case '_draggedoverTarget':
        $draggedoverTarget = value as FabricObject?;
        break;
      case '_dragSource':
        $dragSource = value as FabricObject?;
        break;
      case '_dropTarget':
        $dropTarget = value as FabricObject?;
        break;
      case '_isClick':
        $isClick = value == true;
        break;
      case 'textEditingManager':
        textEditingManager = value as TextEditingManager;
        break;
      default:
        super.setProperty(key, value);
    }
  }

  @override
  bool hasProperty(String key) {
    switch (key) {
      case 'enablePointerEvents':
      case 'textEditingManager':
        return true;
      case 'mainTouchId':
      case '_willAddMouseDown':
      case '_draggedoverTarget':
      case '_dragSource':
      case '_dropTarget':
        return getProperty(key) != null;
      default:
        return super.hasProperty(key);
    }
  }

  /// return an event prefix pointer or mouse.
  /// @private
  String $getEventPrefix() {
    return enablePointerEvents ? 'pointer' : 'mouse';
  }

  void addOrRemove(TListenerFunctor functor, [bool forTouch = false]) {
    final canvasElement = upperCanvasEl, eventTypePrefix = $getEventPrefix();
    functor(getWindowFromElement(canvasElement), 'resize', _jsOnResize);
    functor(canvasElement, '${eventTypePrefix}down', _jsOnMouseDown);
    functor(
      canvasElement,
      '${eventTypePrefix}move',
      _jsOnMouseMove,
      _addEventOptions,
    );
    functor(canvasElement, '${eventTypePrefix}out', _jsOnMouseOut);
    functor(canvasElement, '${eventTypePrefix}enter', _jsOnMouseEnter);
    functor(canvasElement, 'wheel', _jsOnMouseWheel,
        web.AddEventListenerOptions(passive: false));
    functor(canvasElement, 'contextmenu', _jsOnContextMenu);
    if (!forTouch) {
      functor(canvasElement, 'click', _jsOnClick);
      functor(canvasElement, 'dblclick', _jsOnClick);
    }
    functor(canvasElement, 'dragstart', _jsOnDragStart);
    functor(canvasElement, 'dragend', _jsOnDragEnd);
    functor(canvasElement, 'dragover', _jsOnDragOver);
    functor(canvasElement, 'dragenter', _jsOnDragEnter);
    functor(canvasElement, 'dragleave', _jsOnDragLeave);
    functor(canvasElement, 'drop', _jsOnDrop);
    if (!enablePointerEvents) {
      functor(canvasElement, 'touchstart', _jsOnTouchStart, _addEventOptions);
    }
  }

  /// Removes all event listeners, used when disposing the instance
  void removeListeners() {
    addOrRemove(_removeListener);
    // if you dispose on a mouseDown, before mouse up, you need to clean document to...
    final eventTypePrefix = $getEventPrefix();
    final doc = getDocumentFromElement(upperCanvasEl);
    _removeListener(
      doc,
      '${eventTypePrefix}up',
      _jsOnMouseUp,
    );
    _removeListener(
      doc,
      'touchend',
      _jsOnTouchEnd,
      _addEventOptions,
    );
    _removeListener(
      doc,
      '${eventTypePrefix}move',
      _jsOnMouseMove,
      _addEventOptions,
    );
    _removeListener(
      doc,
      'touchmove',
      _jsOnMouseMove,
      _addEventOptions,
    );
    $willAddMouseDown?.cancel();
  }

  /// @private
  /// @param {Event} [e] Event object fired on wheel event
  void $onMouseWheel(TPointerEvent e) {
    $cacheTransformEventData(e);
    $handleEvent(e, 'wheel');
    $resetTransformEventData();
  }

  /// @private
  /// @param {Event} e Event object fired on mousedown
  void $onMouseOut(TPointerEvent e) {
    final target = $hoveredTarget;
    final shared = <String, dynamic>{
      'e': e,
      ..._getEventPoints(this, e),
    };
    fire('mouse:out', <String, dynamic>{...shared, 'target': target});
    $hoveredTarget = null;
    target?.fire('mouseout', <String, dynamic>{...shared});
    for (final nestedTarget in $hoveredTargets) {
      fire('mouse:out', <String, dynamic>{...shared, 'target': nestedTarget});
      nestedTarget.fire('mouseout', <String, dynamic>{...shared});
    }
    $hoveredTargets = <FabricObject>[];
  }

  /// @private
  /// Used when the mouse cursor enter the canvas from outside
  /// @param {Event} e Event object fired on mouseenter
  void $onMouseEnter(TPointerEvent e) {
    // This find target and consequent 'mouse:over' is used to
    // clear old instances on hovered target.
    // calling findTarget has the side effect of killing target.__corner.
    // as a short term fix we are not firing this if we are currently transforming.
    // as a long term fix we need to separate the action of finding a target with the
    // side effects we added to it.
    final target = findTarget(e).target;
    // we fire the event only when there is no target, if there is a target, the specific
    // target event will fire.
    if ($currentTransform == null && target == null) {
      fire('mouse:over', <String, dynamic>{
        'e': e,
        ..._getEventPoints(this, e),
      });
      $hoveredTarget = null;
      $hoveredTargets = <FabricObject>[];
    }
  }

  /// supports native like text dragging
  /// @private
  /// @param {DragEvent} e
  void $onDragStart(web.DragEvent e) {
    $isClick = false;
    final activeObject = getActiveObject();
    if (activeObject != null && activeObject.onDragStart(e)) {
      $dragSource = activeObject;
      final options = <String, dynamic>{'e': e, 'target': activeObject};
      fire('dragstart', options);
      activeObject.fire('dragstart', options);
      _addListener(
        upperCanvasEl,
        'drag',
        _jsOnDragProgress,
      );
      return;
    }
    stopEvent(e);
  }

  /// First we clear top context where the effects are being rendered.
  /// Then we render the effects.
  /// Doing so will render the correct effect for all cases including an overlap between `source` and `target`.
  /// @private
  void $renderDragEffects(
    web.DragEvent e, [
    FabricObject? source,
    FabricObject? target,
  ]) {
    var dirty = false;
    // clear top context
    final dropTarget = $dropTarget;
    if (dropTarget != null &&
        !identical(dropTarget, source) &&
        !identical(dropTarget, target)) {
      dropTarget.clearContextTop();
      dirty = true;
    }
    source?.clearContextTop();
    if (!identical(target, source)) {
      target?.clearContextTop();
    }
    // render effects
    final ctx = contextTop;
    ctx.save();
    final v = viewportTransform;
    ctx.transform(v[0], v[1], v[2], v[3], v[4], v[5]);
    if (source != null) {
      ctx.save();
      source.transform(ctx);
      source.renderDragSourceEffect(e);
      ctx.restore();
      dirty = true;
    }
    if (target != null) {
      ctx.save();
      target.transform(ctx);
      target.renderDropTargetEffect(e);
      ctx.restore();
      dirty = true;
    }
    ctx.restore();
    if (dirty) {
      contextTopDirty = true;
    }
  }

  /// supports native like text dragging
  /// https://developer.mozilla.org/en-US/docs/Web/API/HTML_Drag_and_Drop_API/Drag_operations#finishing_a_drag
  /// @private
  /// @param {DragEvent} e
  void $onDragEnd(web.DragEvent e) {
    final currentSubTargets = findTarget(e).currentSubTargets;
    final dataTransfer = e.dataTransfer;
    final didDrop = dataTransfer != null && dataTransfer.dropEffect != NONE,
        dropTarget = didDrop ? $activeObject : null,
        options = <String, dynamic>{
          'e': e,
          'target': $dragSource,
          'subTargets': currentSubTargets,
          'dragSource': $dragSource,
          'didDrop': didDrop,
          'dropTarget': dropTarget,
        };
    _removeListener(
      upperCanvasEl,
      'drag',
      _jsOnDragProgress,
    );
    fire('dragend', options);
    $dragSource?.fire('dragend', options);
    $dragSource = null;
    // we need to call mouse up synthetically because the browser won't
    $onMouseUp(e);
  }

  /// fire `drag` event on canvas and drag source
  /// @private
  /// @param {DragEvent} e
  void $onDragProgress(web.DragEvent e) {
    final options = <String, dynamic>{
      'e': e,
      'target': $dragSource,
      'dragSource': $dragSource,
      'dropTarget': $draggedoverTarget,
    };
    fire('drag', options);
    $dragSource?.fire('drag', options);
  }

  /// prevent default to allow drop event to be fired
  /// https://developer.mozilla.org/en-US/docs/Web/API/HTML_Drag_and_Drop_API/Drag_operations#specifying_drop_targets
  /// @private
  /// @param {DragEvent} [e] Event object fired on Event.js shake
  void $onDragOver(web.DragEvent e) {
    const eventType = 'dragover';
    final info = findTarget(e);
    final target = info.currentContainer,
        currentSubTargets = info.currentSubTargets;
    final dragSource = $dragSource;
    final options = <String, dynamic>{
      'e': e,
      'target': target,
      'subTargets': currentSubTargets,
      'dragSource': dragSource,
      'canDrop': false,
      'dropTarget': null,
    };
    FabricObject? dropTarget;
    //  fire on canvas
    fire(eventType, options);
    //  make sure we fire dragenter events before dragover
    //  if dragleave is needed, object will not fire dragover so we don't need to trouble ourselves with it
    $fireEnterLeaveEvents(e, target, options);
    if (target != null) {
      if (target.canDrop(e)) {
        dropTarget = target;
      }
      target.fire(eventType, options);
    }
    //  propagate the event to subtargets
    for (var i = 0; i < currentSubTargets.length; i++) {
      final subTarget = currentSubTargets[i];
      // accept event only if previous targets didn't (the accepting target calls `preventDefault` to inform that the event is taken)
      // TODO: verify if those should loop in inverse order then?
      // what is the order of subtargets?
      if (subTarget.canDrop(e)) {
        dropTarget = subTarget;
      }
      subTarget.fire(eventType, options);
    }
    //  render drag effects now that relations between source and target is clear
    $renderDragEffects(e, dragSource, dropTarget);
    $dropTarget = dropTarget;
  }

  /// fire `dragleave` on `dragover` targets
  /// @private
  /// @param {Event} [e] Event object fired on Event.js shake
  void $onDragEnter(web.DragEvent e) {
    final info = findTarget(e);
    final currentContainer = info.currentContainer,
        currentSubTargets = info.currentSubTargets;
    final options = <String, dynamic>{
      'e': e,
      'target': currentContainer,
      'subTargets': currentSubTargets,
      'dragSource': $dragSource,
    };
    fire('dragenter', options);
    //  fire dragenter on targets
    $fireEnterLeaveEvents(e, currentContainer, options);
  }

  /// fire `dragleave` on `dragover` targets
  /// @private
  /// @param {Event} [e] Event object fired on Event.js shake
  void $onDragLeave(web.DragEvent e) {
    final currentSubTargets = findTarget(e).currentSubTargets;
    final options = <String, dynamic>{
      'e': e,
      'target': $draggedoverTarget,
      'subTargets': currentSubTargets,
      'dragSource': $dragSource,
    };
    fire('dragleave', options);

    //  fire dragleave on targets
    $fireEnterLeaveEvents(e, null, options);
    $renderDragEffects(e, $dragSource);
    $dropTarget = null;
    $hoveredTargets = <FabricObject>[];
  }

  /// `drop:before` is a an event that allows you to schedule logic
  /// before the `drop` event. Prefer `drop` event always, but if you need
  /// to run some drop-disabling logic on an event, since there is no way
  /// to handle event handlers ordering, use `drop:before`
  /// @private
  /// @param {Event} e
  void $onDrop(web.DragEvent e) {
    final info = findTarget(e);
    final currentContainer = info.currentContainer,
        currentSubTargets = info.currentSubTargets;
    final options = $basicEventHandler('drop:before', <String, dynamic>{
      'e': e,
      'target': currentContainer,
      'subTargets': currentSubTargets,
      'dragSource': $dragSource,
      ..._getEventPoints(this, e),
    });
    //  will be set by the drop target
    options['didDrop'] = false;
    //  will be set by the drop target, used in case options.target refuses the drop
    options['dropTarget'] = null;
    //  fire `drop`
    $basicEventHandler('drop', options);
    //  inform canvas of the drop
    //  we do this because canvas was unaware of what happened at the time the `drop` event was fired on it
    //  use for side effects
    fire('drop:after', options);
  }

  /// @private
  /// @param {Event} e Event object fired on mousedown
  bool $onContextMenu(TPointerEvent e) {
    final info = findTarget(e);
    final options = $basicEventHandler('contextmenu:before', <String, dynamic>{
      'e': e,
      'target': info.target,
      'subTargets': info.subTargets,
    });
    // TODO: this line is silly because the dev can subscribe to the event and prevent it themselves
    if (stopContextMenu) {
      stopEvent(e);
    }
    $basicEventHandler('contextmenu', options);
    return false;
  }

  /// @private
  /// @param {Event} e Event object fired on mousedown
  void $onClick(TPointerEvent e) {
    final clicks = (e as web.UIEvent).detail;
    if (clicks > 3 || clicks < 2) return;
    $cacheTransformEventData(e);
    if (clicks == 2 && e.type == 'dblclick') {
      $handleEvent(e, 'dblclick');
    }
    if (clicks == 3) {
      $handleEvent(e, 'tripleclick');
    }
    $resetTransformEventData();
  }

  /// This supports gesture event firing
  /// It is a method to keep some code organized, it exposes private methods
  /// in a way that works and still keep them private
  /// This is supposed to mirror _handleEvent
  void fireEventFromPointerEvent(
    TPointerEvent e,
    String eventName,
    String secondaryName, [
    Map<String, dynamic> extraData = const <String, dynamic>{},
  ]) {
    $cacheTransformEventData(e);
    final info = findTarget(e);
    final target = info.target, subTargets = info.subTargets;
    final options = <String, dynamic>{
      'e': e,
      'target': target,
      'subTargets': subTargets,
      ..._getEventPoints(this, e),
      'transform': $currentTransform,
      ...extraData,
    };
    fire(eventName, options);
    // this may be a little be more complicated of what we want to handle
    target?.fire(secondaryName, options);
    for (var i = 0; i < subTargets.length; i++) {
      if (!identical(subTargets[i], target)) {
        subTargets[i].fire(secondaryName, options);
      }
    }
    $resetTransformEventData();
  }

  /// Return a the id of an event.
  /// returns either the pointerId or the identifier or 0 for the mouse event
  /// @private
  /// @param {Event} evt Event object
  int? getPointerId(TPointerEvent evt) {
    if (evt.isA<web.TouchEvent>()) {
      final changedTouches = (evt as web.TouchEvent).changedTouches;
      return changedTouches.length > 0
          ? changedTouches.item(0)!.identifier
          : null;
    }

    if (enablePointerEvents) {
      return (_eventProp(evt, 'pointerId') as num?)?.toInt();
    }

    return -1;
  }

  /// Determines if an event has the id of the event that is considered main
  /// @private
  /// @param {evt} event Event object
  bool $isMainEvent(TPointerEvent evt) {
    final isPrimary = _eventProp(evt, 'isPrimary');
    if (isPrimary == true) {
      return true;
    }
    if (isPrimary == false) {
      return false;
    }
    final isTouch = evt.isA<web.TouchEvent>();
    // `type` read dynamically: a partial event may lack it (JS `undefined`)
    if (_eventProp(evt, 'type') == 'touchend' &&
        isTouch &&
        (evt as web.TouchEvent).touches.length == 0) {
      return true;
    }
    if (isTouch) {
      final changedTouches = (evt as web.TouchEvent).changedTouches;
      return changedTouches.item(0)?.identifier == mainTouchId;
    }
    return true;
  }

  /// @private
  /// @param {Event} e Event object fired on mousedown
  void $onTouchStart(TPointerEvent e) {
    $cacheTransformEventData(e);
    // we will prevent scrolling if allowTouchScrolling is not enabled and
    var shouldPreventScrolling = !allowTouchScrolling;
    final currentActiveObject = $activeObject;
    mainTouchId ??= getPointerId(e);
    $$onMouseDown(e);
    // a `mouse:down` subscriber may have disposed the canvas, everything below
    // reads DOM that `dispose` has torn down and registers document listeners
    // that `removeListeners` can no longer remove
    if (disposed || destroyed) {
      return;
    }
    final target = findTarget(e).target;
    // after executing fabric logic for mouse down let's see
    // if we didn't change target or if we are drawing
    // we want to prevent scrolling anyway
    if (isDrawingMode ||
        (currentActiveObject != null &&
            identical(target, currentActiveObject))) {
      shouldPreventScrolling = true;
    }
    // prevent default, will block scrolling from start
    if (shouldPreventScrolling) {
      e.preventDefault();
    }
    final canvasElement = upperCanvasEl, eventTypePrefix = $getEventPrefix();
    final doc = getDocumentFromElement(canvasElement);
    _addListener(
      doc,
      'touchend',
      _jsOnTouchEnd,
      _addEventOptions,
    );
    // if we scroll don't register the touch move event
    if (shouldPreventScrolling) {
      _addListener(
        doc,
        'touchmove',
        _jsOnMouseMove,
        _addEventOptions,
      );
    }
    // Unbind mousedown to prevent double triggers from touch devices
    _removeListener(
      canvasElement,
      '${eventTypePrefix}down',
      _jsOnMouseDown,
    );
    $resetTransformEventData();
  }

  /// @private
  /// @param {Event} e Event object fired on mousedown
  void $onMouseDown(TPointerEvent e) {
    $cacheTransformEventData(e);
    $$onMouseDown(e);
    // a `mouse:down` subscriber may have disposed the canvas, everything below
    // reads DOM that `dispose` has torn down and registers document listeners
    // that `removeListeners` can no longer remove
    if (disposed || destroyed) {
      return;
    }
    final canvasElement = upperCanvasEl, eventTypePrefix = $getEventPrefix();
    // switch from moving on the canvas element to moving on the document
    _removeListener(
      canvasElement,
      '${eventTypePrefix}move',
      _jsOnMouseMove,
      _addEventOptions,
    );
    final doc = getDocumentFromElement(canvasElement);
    _addListener(doc, '${eventTypePrefix}up', _jsOnMouseUp);
    _addListener(
      doc,
      '${eventTypePrefix}move',
      _jsOnMouseMove,
      _addEventOptions,
    );
    $resetTransformEventData();
  }

  /// @private
  /// @param {Event} e Event object fired on mousedown
  void $onTouchEnd(TPointerEvent e) {
    if ((e as web.TouchEvent).touches.length > 0) {
      // if there are still touches stop here
      return;
    }
    $cacheTransformEventData(e);
    $$onMouseUp(e);
    $resetTransformEventData();
    mainTouchId = null;
    final eventTypePrefix = $getEventPrefix();
    final doc = getDocumentFromElement(upperCanvasEl);
    _removeListener(
      doc,
      'touchend',
      _jsOnTouchEnd,
      _addEventOptions,
    );
    _removeListener(
      doc,
      'touchmove',
      _jsOnMouseMove,
      _addEventOptions,
    );
    $willAddMouseDown?.cancel();
    $willAddMouseDown = Timer(const Duration(milliseconds: 400), () {
      // Wait 400ms before rebinding mousedown to prevent double triggers
      // from touch devices
      _addListener(
        upperCanvasEl,
        '${eventTypePrefix}down',
        _jsOnMouseDown,
      );
      $willAddMouseDown = null;
    });
  }

  /// @private
  /// @param {Event} e Event object fired on mouseup
  void $onMouseUp(TPointerEvent e) {
    $cacheTransformEventData(e);
    $$onMouseUp(e);
    // a `mouse:up` subscriber may have disposed the canvas, everything below
    // reads DOM that `dispose` has torn down
    if (disposed || destroyed) {
      return;
    }
    final canvasElement = upperCanvasEl, eventTypePrefix = $getEventPrefix();
    if ($isMainEvent(e)) {
      final doc = getDocumentFromElement(upperCanvasEl);
      _removeListener(
        doc,
        '${eventTypePrefix}up',
        _jsOnMouseUp,
      );
      _removeListener(
        doc,
        '${eventTypePrefix}move',
        _jsOnMouseMove,
        _addEventOptions,
      );
      _addListener(
        canvasElement,
        '${eventTypePrefix}move',
        _jsOnMouseMove,
        _addEventOptions,
      );
    }
    $resetTransformEventData();
  }

  /// @private
  /// @param {Event} e Event object fired on mousemove
  void $onMouseMove(TPointerEvent e) {
    $cacheTransformEventData(e);

    final activeObject = getActiveObject();
    if (!allowTouchScrolling &&
        (activeObject == null ||
            // a drag event sequence is started by the active object flagging itself on mousedown / mousedown:before
            // we must not prevent the event's default behavior in order for the window to start dragging
            !activeObject.shouldStartDragging(e))) {
      e.preventDefault();
    }
    $$onMouseMove(e);
    $resetTransformEventData();
  }

  /// @private
  void $onResize() {
    calcOffset();
    $resetTransformEventData();
  }

  /// Decides whether the canvas should be redrawn in mouseup and mousedown events.
  /// @private
  /// @param {Object} target
  bool $shouldRender(FabricObject? target) {
    final activeObject = getActiveObject();
    // if just one of them is available or if they are both but are different objects
    // this covers: switch of target, from target to no target, selection of target
    // multiSelection with key and mouse
    return (activeObject != null) != (target != null) ||
        (activeObject != null &&
            target != null &&
            !identical(activeObject, target));
  }

  /// Method that defines the actions when mouse is released on canvas.
  /// The method resets the currentTransform parameters, store the image corner
  /// position in the image object and render the canvas on top.
  /// @private
  /// @param {Event} e Event object fired on mouseup
  void $$onMouseUp(TPointerEvent e) {
    $handleEvent(e, 'up:before');

    final transform = $currentTransform;
    final isClick = $isClick;
    final target = findTarget(e).target;

    // if right/middle click just fire events and return
    // target undefined will make the _handleEvent search the target
    final button = _eventProp(e, 'button');
    if (button is num && button != 0) {
      if ((fireMiddleClick && button == 1) || (fireRightClick && button == 2)) {
        $handleEvent(e, 'up');
      }
      return;
    }

    if (isDrawingMode && $isCurrentlyDrawing) {
      $onMouseUpInDrawingMode(e);
      return;
    }

    if (!$isMainEvent(e)) {
      return;
    }
    var shouldRender = false;
    if (transform != null) {
      $finalizeCurrentTransform(e);
      shouldRender = transform.actionPerformed;
    }
    if (!isClick) {
      final targetWasActive = identical(target, $activeObject);
      handleSelection(e);
      if (!shouldRender) {
        shouldRender = $shouldRender(target) ||
            (!targetWasActive && identical(target, $activeObject));
      }
    }
    Point? pointer;
    String? corner;
    if (target != null) {
      final found = target.findControl(
        getViewportPoint(e),
        isTouchEvent(e),
      );
      final key = found?.key, control = found?.control;
      corner = key;
      if (target.selectable &&
          !identical(target, $activeObject) &&
          target.activeOn == 'up') {
        setActiveObject(target, e);
        shouldRender = true;
      } else if (control != null) {
        final mouseUpHandler = control.getMouseUpHandler(e, target, control);
        if (mouseUpHandler != null) {
          pointer = getScenePoint(e);
          mouseUpHandler(e, transform, pointer.x, pointer.y);
        }
      }
      target.isMoving = false;
    }
    // if we are ending up a transform on a different control or a new object
    // fire the original mouse up from the corner that started the transform
    if (transform != null &&
        (!identical(transform.target, target) || transform.corner != corner)) {
      final originalControl = transform.target.controls[transform.corner],
          originalMouseUpHandler = originalControl?.getMouseUpHandler(
            e,
            transform.target,
            originalControl,
          );
      pointer = pointer ?? getScenePoint(e);
      if (originalMouseUpHandler != null) {
        originalMouseUpHandler(
          e,
          transform,
          pointer.x,
          pointer.y,
        );
      }
    }
    $setCursorFromEvent(e, target);
    $handleEvent(e, 'up');
    $groupSelector = null;
    $currentTransform = null;
    // reset the target information about which corner is selected
    if (target != null) {
      target.$$corner = null;
    }
    if (shouldRender) {
      requestRenderAll();
    } else if (!isClick &&
        // TS `!(this._activeObject as IText)?.isEditing` (duck typed).
        $activeObject?.getProperty('isEditing') != true) {
      renderTop();
    }
  }

  /// Fires [eventType] on the canvas, on `options['target']` and on the
  /// `options['subTargets']`. Returns the (shared) options map.
  Map<String, dynamic> $basicEventHandler(
    String eventType,
    Map<String, dynamic> options,
  ) {
    final target = options['target'] as FabricObject?;
    final subTargets = (options['subTargets'] as List?)?.cast<FabricObject>() ??
        const <FabricObject>[];
    fire(eventType, options);
    target?.fire(eventType, options);
    for (var i = 0; i < subTargets.length; i++) {
      if (!identical(subTargets[i], target)) {
        subTargets[i].fire(eventType, options);
      }
    }
    return options;
  }

  /// @private
  /// Handle event firing for target and subtargets
  /// @param {TPointerEvent} e event from mouse
  /// @param {TPointerEventNames} eventType
  void $handleEvent(
    TPointerEvent e,
    String eventType, [
    Map<String, dynamic>? extraData,
  ]) {
    final info = findTarget(e);
    final target = info.target, subTargets = info.subTargets;
    final options = <String, dynamic>{
      'e': e,
      'target': target,
      'subTargets': subTargets,
      ..._getEventPoints(this, e),
      'transform': $currentTransform,
      if (eventType == 'down:before' || eventType == 'down') ...?extraData,
    };
    if (eventType == 'up:before' || eventType == 'up') {
      options['isClick'] = $isClick;
    }

    fire('mouse:$eventType', options);
    // this may be a little be more complicated of what we want to handle
    target?.fire('mouse$eventType', options);
    for (var i = 0; i < subTargets.length; i++) {
      if (!identical(subTargets[i], target)) {
        subTargets[i].fire('mouse$eventType', options);
      }
    }
  }

  /// @private
  /// @param {Event} e Event object fired on mousedown
  void $onMouseDownInDrawingMode(TPointerEvent e) {
    $isCurrentlyDrawing = true;
    if (getActiveObject() != null) {
      discardActiveObject(e);
      requestRenderAll();
    }
    // TODO: this is a scene point so it should be renamed
    final pointer = getScenePoint(e);
    freeDrawingBrush?.onMouseDown(pointer, <String, dynamic>{
      'e': e,
      'pointer': pointer,
    });
    $handleEvent(e, 'down', <String, dynamic>{'alreadySelected': false});
  }

  /// @private
  /// @param {Event} e Event object fired on mousemove
  void $onMouseMoveInDrawingMode(TPointerEvent e) {
    if ($isCurrentlyDrawing) {
      final pointer = getScenePoint(e);
      freeDrawingBrush?.onMouseMove(pointer, <String, dynamic>{
        'e': e,
        // this is an absolute pointer, the naming is wrong
        'pointer': pointer,
      });
    }
    setCursor(freeDrawingCursor);
    $handleEvent(e, 'move');
  }

  /// @private
  /// @param {Event} e Event object fired on mouseup
  void $onMouseUpInDrawingMode(TPointerEvent e) {
    final pointer = getScenePoint(e);
    final brush = freeDrawingBrush;
    if (brush != null) {
      $isCurrentlyDrawing = brush.onMouseUp(<String, dynamic>{
            'e': e,
            // this is an absolute pointer, the naming is wrong
            'pointer': pointer,
          }) ==
          true;
    } else {
      $isCurrentlyDrawing = false;
    }
    $handleEvent(e, 'up');
  }

  /// Method that defines the actions when mouse is clicked on canvas.
  /// The method inits the currentTransform parameters and renders all the
  /// canvas so the current image can be placed on the top canvas and the rest
  /// in on the container one.
  /// @private
  /// @param {Event} e Event object fired on mousedown
  void $$onMouseDown(TPointerEvent e) {
    $isClick = true;
    $handleEvent(e, 'down:before');

    var target = findTarget(e).target;
    var alreadySelected = target != null && identical(target, $activeObject);
    // if right/middle click just fire events
    final button = _eventProp(e, 'button');
    if (button is num && button != 0) {
      if ((fireMiddleClick && button == 1) || (fireRightClick && button == 2)) {
        $handleEvent(e, 'down', <String, dynamic>{
          'alreadySelected': alreadySelected,
        });
      }
      return;
    }

    if (isDrawingMode) {
      $onMouseDownInDrawingMode(e);
      return;
    }

    if (!$isMainEvent(e)) {
      return;
    }

    // ignore if some object is being transformed at this moment
    if ($currentTransform != null) {
      return;
    }

    var shouldRender = $shouldRender(target);
    var grouped = false;
    if (handleMultiSelection(e, target)) {
      // active object might have changed while grouping
      target = $activeObject;
      grouped = true;
      shouldRender = true;
    } else if ($shouldClearSelection(e, target)) {
      discardActiveObject(e);
    }
    // we start a group selector rectangle if
    // selection is enabled
    // and there is no target, or the following 3 conditions are satisfied:
    // target is not selectable ( otherwise we selected it )
    // target is not editing
    // target is not already selected ( otherwise we drag )
    if (selection &&
        (target == null ||
            (!target.selectable &&
                // TS `!(target as IText).isEditing` (duck typed: any
                // object exposing a truthy `isEditing` counts)
                target.getProperty('isEditing') != true &&
                !identical(target, $activeObject)))) {
      final p = getScenePoint(e);
      $groupSelector = TGroupSelector(
        x: p.x,
        y: p.y,
        deltaY: 0,
        deltaX: 0,
      );
    }

    // check again because things could have changed
    alreadySelected = target != null && identical(target, $activeObject);
    if (target != null) {
      if (target.selectable && target.activeOn == 'down') {
        setActiveObject(target, e);
      }
      final handle = target.findControl(
        getViewportPoint(e),
        isTouchEvent(e),
      );
      if (identical(target, $activeObject) && (handle != null || !grouped)) {
        $setupCurrentTransform(e, target, alreadySelected);
        final control = handle?.control,
            pointer = getScenePoint(e),
            mouseDownHandler = control?.getMouseDownHandler(e, target, control);
        if (mouseDownHandler != null) {
          mouseDownHandler(
            e,
            $currentTransform,
            pointer.x,
            pointer.y,
          );
        }
      }
    }
    //  we clear `_objectsToRender` in case of a change in order to repopulate it at rendering
    //  run before firing the `down` event to give the dev a chance to populate it themselves
    if (shouldRender) {
      $objectsToRender = null;
    }
    $handleEvent(e, 'down', <String, dynamic>{
      'alreadySelected': alreadySelected,
    });
    // we must renderAll so that we update the visuals
    if (shouldRender) {
      requestRenderAll();
    }
  }

  /// reset cache form common information needed during event processing
  /// @private
  @override
  void $resetTransformEventData() {
    $targetInfo = null;
    $viewportPoint = null;
    $scenePoint = null;
  }

  /// Cache common information needed during event processing
  /// @private
  /// @param {Event} e Event object fired on event
  void $cacheTransformEventData(TPointerEvent e) {
    // reset in order to avoid stale caching
    $resetTransformEventData();
    $viewportPoint = getViewportPoint(e);
    $scenePoint = sendPointToPlane(
      $viewportPoint!,
      null,
      viewportTransform,
    );
    $targetInfo = findTarget(e);
    // TODO: investigate better if this can be made less implicit in the code
    final currentTransform = $currentTransform;
    if (currentTransform != null) {
      $targetInfo!.target = currentTransform.target;
    }
  }

  /// Method that defines the actions when mouse is hovering the canvas.
  /// The currentTransform parameter will define whether the user is rotating/scaling/translating
  /// an image or neither of them (only hovering). A group selection is also possible and would cancel
  /// all any other type of action.
  /// In case of an image transformation only the top canvas will be rendered.
  /// @private
  /// @param {Event} e Event object fired on mousemove
  void $$onMouseMove(TPointerEvent e) {
    $isClick = false;
    $handleEvent(e, 'move:before');

    if (isDrawingMode) {
      $onMouseMoveInDrawingMode(e);
      return;
    }

    if (!$isMainEvent(e)) {
      return;
    }

    final groupSelector = $groupSelector;

    // We initially clicked in an empty area, so we draw a box for multiple selection
    if (groupSelector != null) {
      final pointer = getScenePoint(e);

      groupSelector.deltaX = pointer.x - groupSelector.x;
      groupSelector.deltaY = pointer.y - groupSelector.y;

      renderTop();
    } else if ($currentTransform != null) {
      $transformObject(e);
    } else {
      final target = findTarget(e).target;
      $setCursorFromEvent(e, target);
      $fireOverOutEvents(e, target);
    }
    textEditingManager.onMouseMove(e);
    $handleEvent(e, 'move');
  }

  /// Manage the mouseout, mouseover events for the fabric object on the canvas
  /// @param {Fabric.Object} target the target where the target from the mousemove event
  /// @param {Event} e Event object fired on mousemove
  /// @private
  void $fireOverOutEvents(TPointerEvent e, [FabricObject? target]) {
    final hoveredTarget = $hoveredTarget,
        hoveredTargets = $hoveredTargets,
        info = findTarget(e),
        subTargets = info.subTargets,
        actualTarget = info.currentTarget,
        length = math.max(hoveredTargets.length, subTargets.length);

    fireSyntheticInOutEvents('mouse', <String, dynamic>{
      'e': e,
      'target': target,
      'oldTarget': hoveredTarget,
      'actualTarget': actualTarget,
      'oldActualTarget': $hoveredActualTarget,
      'fireCanvas': true,
    });
    for (var i = 0; i < length; i++) {
      final sub = i < subTargets.length ? subTargets[i] : null;
      final hovered = i < hoveredTargets.length ? hoveredTargets[i] : null;
      if (identical(sub, target) ||
          (hovered != null && identical(hovered, hoveredTarget))) {
        continue;
      }
      fireSyntheticInOutEvents('mouse', <String, dynamic>{
        'e': e,
        'target': sub,
        'oldTarget': hovered,
      });
    }
    $hoveredActualTarget = actualTarget;
    $hoveredTarget = target;
    $hoveredTargets = subTargets;
  }

  /// Manage the dragEnter, dragLeave events for the fabric objects on the canvas
  /// @param {Fabric.Object} target the target where the target from the onDrag event
  /// @param {Object} data Event object fired on dragover
  /// @private
  void $fireEnterLeaveEvents(
    TPointerEvent e,
    FabricObject? target,
    Map<String, dynamic> data,
  ) {
    final draggedoverTarget = $draggedoverTarget,
        hoveredTargets = $hoveredTargets,
        subTargets = findTarget(e).subTargets,
        length = math.max(hoveredTargets.length, subTargets.length);

    fireSyntheticInOutEvents('drag', <String, dynamic>{
      ...data,
      'target': target,
      'oldTarget': draggedoverTarget,
      'fireCanvas': true,
    });
    for (var i = 0; i < length; i++) {
      fireSyntheticInOutEvents('drag', <String, dynamic>{
        ...data,
        'target': i < subTargets.length ? subTargets[i] : null,
        'oldTarget': i < hoveredTargets.length ? hoveredTargets[i] : null,
      });
    }
    $draggedoverTarget = target;
  }

  /// Manage the synthetic in/out events for the fabric objects on the canvas
  /// @param {Fabric.Object} target the target where the target from the supported events
  /// @param {Object} data Event object fired
  /// @param {Object} config configuration for the function to work
  /// @param {String} config.targetName property on the canvas where the old target is stored
  /// @param {String} [config.canvasEvtOut] name of the event to fire at canvas level for out
  /// @param {String} config.evtOut name of the event to fire for out
  /// @param {String} [config.canvasEvtIn] name of the event to fire at canvas level for in
  /// @param {String} config.evtIn name of the event to fire for in
  /// @private
  ///
  /// [type] is `'mouse'` or `'drag'`; [context] holds `target`, `oldTarget`,
  /// `actualTarget`, `oldActualTarget`, `fireCanvas`, `e` and any extra data.
  void fireSyntheticInOutEvents(String type, Map<String, dynamic> context) {
    final data = Map<String, dynamic>.of(context);
    final target = data.remove('target') as FabricObject?,
        oldTarget = data.remove('oldTarget') as FabricObject?,
        actualTarget = data.remove('actualTarget') as FabricObject?,
        oldActualTarget = data.remove('oldActualTarget') as FabricObject?,
        fireCanvas = data.remove('fireCanvas') == true,
        e = data.remove('e') as web.Event;
    final config = _syntheticEventConfig[type]!;
    final targetIn = config.targetIn,
        targetOut = config.targetOut,
        canvasIn = config.canvasIn,
        canvasOut = config.canvasOut;
    final targetChanged = !identical(oldTarget, target);
    final actualTargetChanged = !identical(oldActualTarget, actualTarget);
    final targetFires = target != null && targetChanged;
    final actualTargetFires = actualTarget != null && actualTargetChanged;
    final oldTargetFires = oldTarget != null && targetChanged;
    final oldActualTargetFires = oldActualTarget != null && actualTargetChanged;
    final commonData = <String, dynamic>{
      ...data,
      'e': e,
      ..._getEventPoints(this, e),
    };

    final outOpt = <String, dynamic>{
      ...commonData,
      'target': oldTarget,
      'nextTarget': target,
      'actualTarget': oldActualTarget,
      'nextActualTarget': actualTarget,
    };
    if (oldTargetFires || oldActualTargetFires) {
      if (fireCanvas) {
        fire(canvasOut, outOpt);
      }
    }
    if (oldTargetFires) {
      oldTarget.fire(targetOut, outOpt);
    }
    if (oldActualTargetFires && !identical(oldTarget, oldActualTarget)) {
      oldActualTarget.fire(targetOut, outOpt);
    }

    final inOpt = <String, dynamic>{
      ...commonData,
      'target': target,
      'previousTarget': oldTarget,
      'actualTarget': actualTarget,
      'previousActualTarget': oldActualTarget,
    };
    if (targetFires || actualTargetFires) {
      if (fireCanvas) {
        fire(canvasIn, inOpt);
      }
    }
    if (targetFires) {
      target.fire(targetIn, inOpt);
    }
    if (actualTargetFires && !identical(actualTarget, target)) {
      actualTarget.fire(targetIn, inOpt);
    }
  }

  /// @private
  /// @param {Event} e Event fired on mousemove
  void $transformObject(TPointerEvent e) {
    final scenePoint = getScenePoint(e),
        transform = $currentTransform!,
        target = transform.target,
        group = target.group,
        //  transform pointer to target's containing coordinate plane
        //  both pointer and object should agree on every point
        localPointer = group != null
            ? sendPointToPlane(
                scenePoint,
                null,
                group.calcTransformMatrix(),
              )
            : scenePoint;
    transform.shiftKey = readModifierKey(e, 'shiftKey');
    transform.altKey = centeredKey != null &&
        centeredKey!.isNotEmpty &&
        readModifierKey(e, centeredKey);

    $performTransformAction(e, transform, localPointer);
    if (transform.actionPerformed) {
      requestRenderAll();
    }
  }

  /// @private
  void $performTransformAction(
    TPointerEvent e,
    Transform transform,
    Point pointer,
  ) {
    final action = transform.action,
        actionHandler = transform.actionHandler,
        target = transform.target;

    final actionPerformed = actionHandler != null &&
        actionHandler(e, transform, pointer.x, pointer.y);
    if (actionPerformed) {
      target.setCoords();
    }

    // this object could be created from the function in the control handlers
    if (action == 'drag' && actionPerformed) {
      transform.target.isMoving = true;
      final targetMoveCursor = transform.target.moveCursor;
      setCursor(
        targetMoveCursor != null && targetMoveCursor.isNotEmpty
            ? targetMoveCursor
            : moveCursor,
      );
    }
    transform.actionPerformed = transform.actionPerformed || actionPerformed;
  }

  /// Sets the cursor depending on where the canvas is being hovered.
  /// Note: very buggy in Opera
  /// @param {Event} e Event object
  /// @param {Object} target Object that the mouse is hovering, if so.
  void $setCursorFromEvent(TPointerEvent e, [FabricObject? target]) {
    if (target == null) {
      setCursor(defaultCursor);
      return;
    }
    final targetHoverCursor = target.hoverCursor;
    var hoverCursor = targetHoverCursor != null && targetHoverCursor.isNotEmpty
        ? targetHoverCursor
        : this.hoverCursor;
    final activeSelection =
            isActiveSelection($activeObject) ? $activeObject : null,
        // only show proper corner when group selection is not active
        corner = (activeSelection == null ||
                !identical(target.group, activeSelection))
            // here we call findTargetCorner always with undefined for the touch parameter.
            // we assume that if you are using a cursor you do not need to interact with
            // the bigger touch area.
            ? target.findControl(getViewportPoint(e))
            : null;

    if (corner != null) {
      final control = corner.control, coord = corner.coord;
      setCursor(control.cursorStyleHandler(e, control, target, coord!));
    } else {
      if (target.getProperty('subTargetCheck') == true) {
        // hoverCursor should come from top-most subTarget,
        // so we walk the array backwards
        final subTargets = findTarget(e).subTargets;
        for (final t in subTargets.reversed) {
          final c = t.hoverCursor;
          hoverCursor = c != null && c.isNotEmpty ? c : hoverCursor;
        }
      }
      setCursor(hoverCursor);
    }
  }

  /// ## Handles multiple selection
  /// - toggles `target` selection (selects/deselects `target` if it isn't/is selected respectively)
  /// - sets the active object in case it is not set or in case there is a single active object left under active selection.
  /// ---
  /// - If the active object is the active selection we add/remove `target` from it
  /// - If not, add the active object and `target` to the active selection and make it the active object.
  /// @TODO rewrite this after find target is refactored
  /// @private
  /// @param {TPointerEvent} e Event object
  /// @param {FabricObject} target target of event to select/deselect
  /// @returns true if grouping occurred
  bool handleMultiSelection(TPointerEvent e, [FabricObject? target]) {
    final activeObject = $activeObject;
    final isAS = isActiveSelection(activeObject);
    if (
        // check if an active object exists on canvas and if the user is pressing the `selectionKey` while canvas supports multi selection.
        activeObject != null &&
            $isSelectionKeyPressed(e) &&
            selection &&
            // on top of that the user also has to hit a target that is selectable.
            target != null &&
            target.selectable &&
            // group target and active object only if they are different objects
            // else we try to find a subtarget of `ActiveSelection`
            (!identical(activeObject, target) || isAS) &&
            //  make sure `activeObject` and `target` aren't ancestors of each other in case `activeObject` is not `ActiveSelection`
            // if it is then we want to remove `target` from it
            (isAS ||
                (!target.isDescendantOf(activeObject) &&
                    !activeObject.isDescendantOf(target))) &&
            //  target accepts selection
            !target.onSelect(<String, dynamic>{'e': e}) &&
            // make sure we are not on top of a control
            activeObject.getActiveControl() == null) {
      if (isAS) {
        final activeSelection = activeObject as ActiveSelection;
        final prevActiveObjects = activeSelection.getObjects();
        var subTargets = <FabricObject>[];
        FabricObject? newTarget = target;
        // const { subTargets: testSubTargets } = this.findTarget(e);
        if (identical(target, activeObject)) {
          final pointer = getScenePoint(e);
          var targetInfo = searchPossibleTargets(
            prevActiveObjects,
            pointer,
          );
          // console.log(testSubTargets.includes(targetInfo.target));
          if (targetInfo.target != null) {
            newTarget = targetInfo.target;
            subTargets = targetInfo.subTargets;
          } else {
            targetInfo = searchPossibleTargets($objects, pointer);
            newTarget = targetInfo.target;
            subTargets = targetInfo.subTargets;
          }
          // if nothing is found bail out
          if (newTarget == null || !newTarget.selectable) {
            return false;
          }
        }
        final t = newTarget;
        if (identical(t.group, activeObject)) {
          // `target` is part of active selection => remove it
          activeSelection.remove(<FabricObject>[t]);
          $hoveredTarget = t;
          $hoveredTargets = subTargets;
          // if after removing an object we are left with one only...
          if (activeSelection.size() == 1) {
            // activate last remaining object
            // deselecting the active selection will remove the remaining object from it
            $setActiveObject(activeSelection.item(0)!, e);
          }
        } else {
          // `target` isn't part of active selection => add it
          activeSelection.multiSelectAdd(<FabricObject>[t]);
          $hoveredTarget = activeObject;
          $hoveredTargets = subTargets;
        }
        $fireSelectionEvents(prevActiveObjects, e);
      } else {
        if (activeObject is IText && activeObject.isEditing) {
          activeObject.exitEditing();
        }
        // add the active object and the target to the active selection and set it as the active object
        final klass = classRegistry.getClass('ActiveSelection');
        final newActiveSelection = Function.apply(klass.create!, [
          <FabricObject>[],
          <String, dynamic>{
            /**
             * it is crucial to pass the canvas ref before calling {@link ActiveSelection#multiSelectAdd}
             * since it uses {@link FabricObject#isInFrontOf} which relies on the canvas ref
             */
            'canvas': this,
          },
        ]) as ActiveSelection;
        newActiveSelection.multiSelectAdd(<FabricObject>[activeObject, target]);
        $hoveredTarget = newActiveSelection;
        // ISSUE 4115: should we consider subTargets here?
        // this._hoveredTargets = [];
        // this._hoveredTargets = this.targets.concat();
        $setActiveObject(newActiveSelection, e);
        $fireSelectionEvents(<FabricObject>[activeObject], e);
      }
      return true;
    }
    return false;
  }

  /// ## Handles selection
  /// - selects objects that are contained in (and possibly intersecting) the selection bounding box
  /// - sets the active object
  /// ---
  /// runs on mouse up after a mouse move
  bool handleSelection(TPointerEvent e) {
    final groupSelector = $groupSelector;
    if (!selection || groupSelector == null) {
      return false;
    }
    final x = groupSelector.x,
        y = groupSelector.y,
        deltaX = groupSelector.deltaX,
        deltaY = groupSelector.deltaY,
        point1 = Point(x, y),
        point2 = point1.add(Point(deltaX, deltaY)),
        tl = point1.min(point2),
        br = point1.max(point2),
        size = br.subtract(tl);

    final collectedObjects = collectObjects(
      TBBox(
        left: tl.x,
        top: tl.y,
        width: size.x,
        height: size.y,
      ),
      includeIntersecting: !selectionFullyContained,
    ).cast<FabricObject>();

    final List<FabricObject> objects =
        // though this method runs only after mouse move the pointer could do a mouse up on the same position as mouse down
        // should it be handled as is?
        point1.eq(point2)
            ? (collectedObjects.isNotEmpty
                ? <FabricObject>[collectedObjects[0]]
                : <FabricObject>[])
            : collectedObjects.length > 1
                ? collectedObjects
                    .where(
                        (object) => !object.onSelect(<String, dynamic>{'e': e}))
                    .toList()
                    .reversed
                    .toList()
                : // `setActiveObject` will call `onSelect(collectedObjects[0])` in this case
                collectedObjects.toList();

    // set active object
    if (objects.length == 1) {
      // set as active object
      setActiveObject(objects[0], e);
    } else if (objects.length > 1) {
      // add to active selection and make it the active object
      final klass = classRegistry.getClass('ActiveSelection');
      setActiveObject(
        Function.apply(klass.create!, [
          objects,
          <String, dynamic>{'canvas': this},
        ]) as ActiveSelection,
        e,
      );
    }

    // cleanup
    $groupSelector = null;
    return true;
  }

  /// Wraps the original toCanvasElement with a function that removes
  /// the context top for the time the function is run.
  /// So we avoid painting side effects on the upper canvas when exporting
  @override
  web.HTMLCanvasElement toCanvasElement([
    double multiplier = 1,
    TToCanvasElementOptions<FabricObject>? options,
  ]) {
    final upper = elements.upper;
    upper.ctx = null;
    try {
      return super.toCanvasElement(multiplier, options);
    } finally {
      upper.ctx = upper.el.getContext('2d') as web.CanvasRenderingContext2D;
    }
  }

  /// @override clear {@link textEditingManager}
  @override
  void clear() {
    textEditingManager.clear();
    super.clear();
  }

  /// @override clear {@link textEditingManager}
  @override
  void destroy() {
    removeListeners();
    textEditingManager.dispose();
    super.destroy();
  }
}
