// Port of fabric.js `src/EventTypeDefs.ts`.
//
// PORT NOTES:
// * Event payloads are plain `Map<String, dynamic>` wrapped in `FabricEvent`
//   (see observable.dart). The TS payload interfaces (`TEvent`,
//   `BasicTransformEvent`, `ModifiedEvent`, `TPointerEventInfo`, ...) are kept
//   as `typedef ... = Map<String, dynamic>` with the expected keys documented,
//   so signatures stay readable.
// * `Transform` (an object literal type in TS) is a Dart class with mutable
//   fields. TS code spreads it and adds extra keys (`{...transform, pointIndex}`,
//   `ScaleTransform`, `SkewTransform`): those extra keys are declared as
//   nullable fields on [Transform] and anything else lands in
//   [Transform.extra] (accessible through `transform['key']`).

// ignore_for_file: constant_identifier_names

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

import 'controls/control.dart';
import 'shapes/object/fabric_object.dart';
import 'shapes/object/interactive_object.dart' show TOCoord;
import 'typedefs.dart';

/// TS: `keyof Pick<MouseEvent | PointerEvent | TouchEvent,
/// 'altKey' | 'shiftKey' | 'ctrlKey' | 'metaKey'>`
typedef ModifierKey = String;

/// TS: `ModifierKey | null | undefined`
typedef TOptionalModifierKey = String?;

/// TS: `MouseEvent | TouchEvent | PointerEvent`
typedef TPointerEvent = web.Event;

/// Port helper (not in TS): reads a modifier key from an event, TS
/// `eventData[key]` (e.g. `e[canvas.altActionKey]`). Returns `false` when the
/// key is null or the event has no such boolean property.
bool readModifierKey(web.Event? eventData, String? key) {
  if (eventData == null || key == null) {
    return false;
  }
  final value = (eventData as JSObject).getProperty<JSAny?>(key.toJS);
  if (value == null) {
    return false;
  }
  final dartValue = value.dartify();
  return dartValue == true;
}

/// TS: `TransformAction<T, R> = (eventData, transform, x, y) => R`
typedef TransformAction<R> = R Function(
    TPointerEvent eventData, Transform transform, double x, double y);

/// Control handlers that define a transformation
/// Those handlers run when the user starts a transform and during a transform
typedef TransformActionHandler = bool Function(
    TPointerEvent eventData, Transform transform, double x, double y);

/// Control handlers that run on control click/down/up
/// Those handlers run with or without a transform defined
///
/// PORT NOTE: `transform` is nullable because the canvas may invoke mouse
/// up handlers without a current transform (TS uses `transform!`).
typedef ControlActionHandler = dynamic Function(
    TPointerEvent eventData, Transform? transform, double x, double y);

/// TS: `ControlCallback<R = void> = (eventData, control, fabricObject) => R`
typedef ControlCallback<R> = R Function(
    TPointerEvent eventData, Control control, FabricObject fabricObject);

/// TS: `ControlCursorCallback<R = string> = (eventData, control, fabricObject, coord) => R`
typedef ControlCursorCallback<R> = R Function(TPointerEvent eventData,
    Control control, FabricObject fabricObject, TOCoord coord);

/// TS: `ReturnType<typeof saveObjectTransform> & { originX, originY, cropX?, cropY? }`
class TransformOriginal {
  TransformOriginal({
    required this.scaleX,
    required this.scaleY,
    required this.skewX,
    required this.skewY,
    required this.angle,
    required this.left,
    required this.top,
    required this.flipX,
    required this.flipY,
    required this.originX,
    required this.originY,
    this.cropX,
    this.cropY,
  });

  /// Builds from the map returned by `saveObjectTransform(target)` plus the
  /// extra keys (TS: `{...saveObjectTransform(target), originX, originY, cropX, cropY}`).
  factory TransformOriginal.fromMap(
    Map<String, dynamic> saved, {
    TOriginX? originX,
    TOriginY? originY,
    double? cropX,
    double? cropY,
  }) =>
      TransformOriginal(
        scaleX: _num(saved['scaleX'], 1),
        scaleY: _num(saved['scaleY'], 1),
        skewX: _num(saved['skewX'], 0),
        skewY: _num(saved['skewY'], 0),
        angle: _num(saved['angle'], 0),
        left: _num(saved['left'], 0),
        top: _num(saved['top'], 0),
        flipX: saved['flipX'] == true,
        flipY: saved['flipY'] == true,
        originX: originX ?? saved['originX'] ?? 'left',
        originY: originY ?? saved['originY'] ?? 'top',
        cropX: cropX ?? (saved['cropX'] as num?)?.toDouble(),
        cropY: cropY ?? (saved['cropY'] as num?)?.toDouble(),
      );

  double scaleX;
  double scaleY;
  double skewX;
  double skewY;
  double angle;
  double left;
  double top;
  bool flipX;
  bool flipY;
  TOriginX originX;
  TOriginY originY;
  double? cropX;
  double? cropY;

  Map<String, dynamic> toMap() => {
        'scaleX': scaleX,
        'scaleY': scaleY,
        'skewX': skewX,
        'skewY': skewY,
        'angle': angle,
        'left': left,
        'flipX': flipX,
        'flipY': flipY,
        'top': top,
        'originX': originX,
        'originY': originY,
        if (cropX != null) 'cropX': cropX,
        if (cropY != null) 'cropY': cropY,
      };

  TransformOriginal copy() => TransformOriginal.fromMap(toMap());

  static double _num(Object? v, double fallback) =>
      v is num ? v.toDouble() : fallback;
}

/// relative to target's containing coordinate plane
/// both agree on every point
class Transform {
  Transform({
    required this.target,
    this.action,
    this.actionHandler,
    required this.corner,
    required this.scaleX,
    required this.scaleY,
    required this.skewX,
    required this.skewY,
    required this.offsetX,
    required this.offsetY,
    required this.originX,
    required this.originY,
    required this.ex,
    required this.ey,
    required this.lastX,
    required this.lastY,
    required this.theta,
    required this.width,
    required this.height,
    required this.shiftKey,
    required this.altKey,
    required this.original,
    this.actionPerformed = false,
    this.gestureScale,
    this.signX,
    this.signY,
    this.skewingSide,
    this.pointIndex,
    this.commandIndex,
    Map<String, dynamic>? extra,
  }) : extra = extra ?? <String, dynamic>{};

  /// TS: `{ ...transform }` (shallow copy, `original` is shared like in JS).
  Transform.from(Transform other)
      : target = other.target,
        action = other.action,
        actionHandler = other.actionHandler,
        corner = other.corner,
        scaleX = other.scaleX,
        scaleY = other.scaleY,
        skewX = other.skewX,
        skewY = other.skewY,
        offsetX = other.offsetX,
        offsetY = other.offsetY,
        originX = other.originX,
        originY = other.originY,
        ex = other.ex,
        ey = other.ey,
        lastX = other.lastX,
        lastY = other.lastY,
        theta = other.theta,
        width = other.width,
        height = other.height,
        shiftKey = other.shiftKey,
        altKey = other.altKey,
        original = other.original,
        actionPerformed = other.actionPerformed,
        gestureScale = other.gestureScale,
        signX = other.signX,
        signY = other.signY,
        skewingSide = other.skewingSide,
        pointIndex = other.pointIndex,
        commandIndex = other.commandIndex,
        extra = Map<String, dynamic>.of(other.extra);

  FabricObject target;
  String? action;
  TransformActionHandler? actionHandler;
  String corner;
  double scaleX;
  double scaleY;
  double skewX;
  double skewY;
  double offsetX;
  double offsetY;
  TOriginX originX;
  TOriginY originY;
  double ex;
  double ey;
  double lastX;
  double lastY;
  TRadian theta;
  double width;
  double height;
  bool shiftKey;
  bool altKey;
  TransformOriginal original;
  bool actionPerformed;

  // ---- extra keys used by specialized transforms ---------------------------

  /// `ScaleTransform.gestureScale` (set by gesture handling).
  double? gestureScale;

  /// `ScaleTransform.signX`
  double? signX;

  /// `ScaleTransform.signY`
  double? signY;

  /// `SkewTransform.skewingSide` (`-1 | 1`)
  double? skewingSide;

  /// poly/path `TTransformAnchor.pointIndex`
  int? pointIndex;

  /// path `commandIndex`
  int? commandIndex;

  /// Any other key added by user code (TS open object).
  final Map<String, dynamic> extra;

  /// TS: `transform[key]`
  Object? operator [](String key) {
    switch (key) {
      case 'target':
        return target;
      case 'action':
        return action;
      case 'actionHandler':
        return actionHandler;
      case 'corner':
        return corner;
      case 'scaleX':
        return scaleX;
      case 'scaleY':
        return scaleY;
      case 'skewX':
        return skewX;
      case 'skewY':
        return skewY;
      case 'offsetX':
        return offsetX;
      case 'offsetY':
        return offsetY;
      case 'originX':
        return originX;
      case 'originY':
        return originY;
      case 'ex':
        return ex;
      case 'ey':
        return ey;
      case 'lastX':
        return lastX;
      case 'lastY':
        return lastY;
      case 'theta':
        return theta;
      case 'width':
        return width;
      case 'height':
        return height;
      case 'shiftKey':
        return shiftKey;
      case 'altKey':
        return altKey;
      case 'original':
        return original;
      case 'actionPerformed':
        return actionPerformed;
      case 'gestureScale':
        return gestureScale;
      case 'signX':
        return signX;
      case 'signY':
        return signY;
      case 'skewingSide':
        return skewingSide;
      case 'pointIndex':
        return pointIndex;
      case 'commandIndex':
        return commandIndex;
      default:
        return extra[key];
    }
  }

  /// TS: `transform[key] = value`
  void operator []=(String key, Object? value) {
    switch (key) {
      case 'target':
        target = value as FabricObject;
        break;
      case 'action':
        action = value as String?;
        break;
      case 'actionHandler':
        actionHandler = value as TransformActionHandler?;
        break;
      case 'corner':
        corner = value as String;
        break;
      case 'scaleX':
        scaleX = (value as num).toDouble();
        break;
      case 'scaleY':
        scaleY = (value as num).toDouble();
        break;
      case 'skewX':
        skewX = (value as num).toDouble();
        break;
      case 'skewY':
        skewY = (value as num).toDouble();
        break;
      case 'offsetX':
        offsetX = (value as num).toDouble();
        break;
      case 'offsetY':
        offsetY = (value as num).toDouble();
        break;
      case 'originX':
        originX = value!;
        break;
      case 'originY':
        originY = value!;
        break;
      case 'ex':
        ex = (value as num).toDouble();
        break;
      case 'ey':
        ey = (value as num).toDouble();
        break;
      case 'lastX':
        lastX = (value as num).toDouble();
        break;
      case 'lastY':
        lastY = (value as num).toDouble();
        break;
      case 'theta':
        theta = (value as num).toDouble();
        break;
      case 'width':
        width = (value as num).toDouble();
        break;
      case 'height':
        height = (value as num).toDouble();
        break;
      case 'shiftKey':
        shiftKey = value == true;
        break;
      case 'altKey':
        altKey = value == true;
        break;
      case 'original':
        original = value as TransformOriginal;
        break;
      case 'actionPerformed':
        actionPerformed = value == true;
        break;
      case 'gestureScale':
        gestureScale = (value as num?)?.toDouble();
        break;
      case 'signX':
        signX = (value as num?)?.toDouble();
        break;
      case 'signY':
        signY = (value as num?)?.toDouble();
        break;
      case 'skewingSide':
        skewingSide = (value as num?)?.toDouble();
        break;
      case 'pointIndex':
        pointIndex = (value as num?)?.toInt();
        break;
      case 'commandIndex':
        commandIndex = (value as num?)?.toInt();
        break;
      default:
        extra[key] = value;
    }
  }
}

// ---- event payloads (documentation typedefs) --------------------------------

/// TS `TEvent<E>`: `{ e: E }`
typedef TEvent = Map<String, dynamic>;

/// TS `BasicTransformEvent`: `{ e, transform: Transform, pointer: Point }`.
/// This pointer is usually a scenePoint. It isn't in the case of actions inside groups,
/// where it becomes a point relative to the group center
typedef BasicTransformEvent = Map<String, dynamic>;

/// TS `ModifiedEvent`: `{ e?, transform?, target: FabricObject, action? }`
typedef ModifiedEvent = Map<String, dynamic>;

/// TS `ModifyPathEvent`: `{ commandIndex: number, pointIndex: number }`
typedef ModifyPathEvent = Map<String, dynamic>;

/// TS `TPointerEventInfo`:
/// `{ e, target?, subTargets?, transform?, scenePoint: Point, viewportPoint: Point }`
typedef TPointerEventInfo = Map<String, dynamic>;

/// TS `DragEventData`:
/// `{ e: DragEvent, target?, subTargets?, dragSource?, canDrop?, didDrop?, dropTarget? }`
typedef DragEventData = Map<String, dynamic>;

/// TS `DropEventData`: `DragEventData & { scenePoint, viewportPoint }`
typedef DropEventData = Map<String, dynamic>;

/// TS `TModificationEvents`:
/// `MOVING | SCALING | ROTATING | SKEWING | RESIZING | MODIFY_POLY | MODIFY_PATH`
typedef TModificationEvents = String;

/// TS `TPointerEventNames`
typedef TPointerEventNames = String;

/// Values of [TModificationEvents].
const List<String> modificationEventNames = [
  'moving',
  'scaling',
  'rotating',
  'skewing',
  'resizing',
  'modifyPoly',
  'modifyPath',
];

/// Values of [TPointerEventNames].
const List<String> pointerEventNames = [
  'down',
  'down:before',
  'move',
  'move:before',
  'up',
  'up:before',
  'dblclick',
  'tripleclick',
  'wheel',
];
