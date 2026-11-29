// Port of fabric.js `src/controls/Control.ts`.
//
// PORT NOTES:
// * In TS any method of a control can be replaced per instance through the
//   constructor options (`new Control({ positionHandler, render, ... })`,
//   which does `Object.assign(this, options)`). In Dart the commonly replaced
//   members are **mutable function fields** (same names, same call syntax:
//   `control.render(ctx, left, top, styleOverride, fabricObject)`), whose
//   default value is a tear-off of the overridable `default<Name>` method.
//   Subclasses that override a TS method override `default<Name>` instead
//   (and call `super.default<Name>`).
// * TS functions that rely on `this` being the control (e.g.
//   `renderCircleControl`, path controls handlers) are written in Dart with
//   the control as an explicit first parameter (`...WithThis` typedefs). When
//   such a function is passed in the options map it is bound to the control
//   (TS `.call(control, ...)` / `.bind(control)`).
// * Function fields: [actionHandler], [mouseDownHandler], [mouseUpHandler],
//   [shouldActivate], [getActionHandler], [getMouseDownHandler],
//   [getMouseUpHandler], [cursorStyleHandler], [getActionName],
//   [getVisibility], [positionHandler], [render].
// * Every `InteractiveFabricObject` parameter is typed as `FabricObject`
//   (the final class, see PORTING_GUIDE §3).

import 'dart:js_interop';

import 'package:web/web.dart' as web;

import '../canvas/canvas.dart';
import '../constants.dart';
import '../event_type_defs.dart';
import '../intersection.dart';
import '../point.dart';
import '../shapes/object/fabric_object.dart';
import '../shapes/object/interactive_object.dart' show TOCoord;
import '../typedefs.dart';
import '../util/misc/matrix.dart';
import '../util/misc/radians_degrees_conversion.dart';
import 'control_rendering.dart';

/// TS: `{ x: TOriginX; y: TOriginY }` (returned by
/// [Control.getTransformAnchorPoint]; values are `String` or `num`).
class TOriginXY {
  TOriginXY({required this.x, required this.y});

  TOriginX x;
  TOriginY y;

  @override
  String toString() => 'TOriginXY(x: $x, y: $y)';
}

/// TS return type of [Control.commonRenderProps].
class ControlCommonRenderProps {
  ControlCommonRenderProps({
    required this.stroke,
    required this.xSize,
    required this.ySize,
    required this.transparentCorners,
    required this.opName,
  });

  bool stroke;
  double xSize;
  double ySize;
  bool transparentCorners;

  /// `'stroke' | 'fill'`
  String opName;
}

/// TS: `Control['shouldActivate']`
typedef ControlShouldActivate = bool Function(String controlKey,
    FabricObject fabricObject, Point pointer, TCornerPoint corners);

/// TS: `Control['getActionHandler']`
typedef ControlGetActionHandler = TransformActionHandler? Function(
    TPointerEvent eventData, FabricObject fabricObject, Control control);

/// TS: `Control['getMouseDownHandler']` / `getMouseUpHandler`
typedef ControlGetMouseHandler = ControlActionHandler? Function(
    TPointerEvent eventData, FabricObject fabricObject, Control control);

/// TS: `Control['getVisibility']`
typedef ControlGetVisibility = bool Function(
    FabricObject fabricObject, String controlKey);

/// TS: `Control['positionHandler']`
typedef ControlPositionHandler = Point Function(Point dim, TMat2D finalMatrix,
    FabricObject fabricObject, Control currentControl);

/// [ControlPositionHandler] receiving the control as `this`.
typedef ControlPositionHandlerWithThis = Point Function(
    Control control,
    Point dim,
    TMat2D finalMatrix,
    FabricObject fabricObject,
    Control currentControl);

/// TS: `Control['render']` (styleOverride may be undefined).
typedef ControlRenderFunction = void Function(
  web.CanvasRenderingContext2D ctx,
  double left,
  double top,
  ControlRenderingStyleOverride? styleOverride,
  FabricObject fabricObject,
);

/// [TransformActionHandler] receiving the control as `this`.
typedef TransformActionHandlerWithThis = bool Function(Control control,
    TPointerEvent eventData, Transform transform, double x, double y);

/// [ControlActionHandler] receiving the control as `this`.
typedef ControlActionHandlerWithThis = dynamic Function(Control control,
    TPointerEvent eventData, Transform? transform, double x, double y);

class Control {
  Control([Map<String, dynamic>? options]) {
    assign(options);
  }

  /// keep track of control visibility.
  /// mainly for backward compatibility.
  /// if you do not want to see a control, you can remove it
  /// from the control set.
  /// @type {Boolean}
  /// @default true
  bool visible = true;

  /// Name of the action that the control will likely execute.
  /// This is optional. FabricJS uses to identify what the user is doing for some
  /// extra optimizations. If you are writing a custom control and you want to know
  /// somewhere else in the code what is going on, you can use this string here.
  /// you can also provide a custom getActionName if your control run multiple actions
  /// depending on some external state.
  /// default to scale since is the most common, used on 4 corners by default
  /// @type {String}
  /// @default 'scale'
  String actionName = SCALE;

  /// Drawing angle of the control.
  /// NOT used for now, but name marked as needed for internal logic
  /// example: to reuse the same drawing function for different rotated controls
  /// @type {Number}
  /// @default 0
  double angle = 0;

  /// Relative position of the control. X
  /// 0,0 is the center of the Object, while -0.5 (left) or 0.5 (right) are the extremities
  /// of the bounding box.
  /// @type {Number}
  /// @default 0
  double x = 0;

  /// Relative position of the control. Y
  /// 0,0 is the center of the Object, while -0.5 (top) or 0.5 (bottom) are the extremities
  /// of the bounding box.
  /// @type {Number}
  /// @default 0
  double y = 0;

  /// Horizontal offset of the control from the defined position. In pixels
  /// Positive offset moves the control to the right, negative to the left.
  /// It used when you want to have position of control that does not scale with
  /// the bounding box. Example: rotation control is placed at x:0, y: 0.5 on
  /// the boundind box, with an offset of 30 pixels vertically. Those 30 pixels will
  /// stay 30 pixels no matter how the object is big. Another example is having 2
  /// controls in the corner, that stay in the same position when the object scale.
  /// of the bounding box.
  /// @type {Number}
  /// @default 0
  double offsetX = 0;

  /// Vertical offset of the control from the defined position. In pixels
  /// Positive offset moves the control to the bottom, negative to the top.
  /// @type {Number}
  /// @default 0
  double offsetY = 0;

  /// Sets the length of the control. If null, defaults to object's cornerSize.
  /// Expects both sizeX and sizeY to be set when set.
  /// @type {?Number}
  /// @default null
  double sizeX = 0;

  /// Sets the height of the control. If null, defaults to object's cornerSize.
  /// Expects both sizeX and sizeY to be set when set.
  /// @type {?Number}
  /// @default null
  double sizeY = 0;

  /// Sets the length of the touch area of the control. If null, defaults to object's touchCornerSize.
  /// Expects both touchSizeX and touchSizeY to be set when set.
  /// @type {?Number}
  /// @default null
  double touchSizeX = 0;

  /// Sets the height of the touch area of the control. If null, defaults to object's touchCornerSize.
  /// Expects both touchSizeX and touchSizeY to be set when set.
  /// @type {?Number}
  /// @default null
  double touchSizeY = 0;

  /// Css cursor style to display when the control is hovered.
  /// if the method `cursorStyleHandler` is provided, this property is ignored.
  /// @type {String}
  /// @default 'crosshair'
  String cursorStyle = 'crosshair';

  /// If controls has an offsetY or offsetX, draw a line that connects
  /// the control to the bounding box
  /// @type {Boolean}
  /// @default false
  bool withConnection = false;

  TOriginXY? transformAnchorPoint;

  /// Storage for unknown option keys (TS `Object.assign` of arbitrary keys).
  final Map<String, dynamic> extraProperties = <String, dynamic>{};

  /// The control actionHandler, provide one to handle action ( control being moved )
  /// @param {Event} eventData the native mouse event
  /// @param {Transform} transformData properties of the current transform
  /// @param {Number} x x position of the cursor
  /// @param {Number} y y position of the cursor
  /// @return {Boolean} true if the action/event modified the object
  TransformActionHandler? actionHandler;

  /// The control handler for mouse down, provide one to handle mouse down on control
  /// @param {Event} eventData the native mouse event
  /// @param {Transform} transformData properties of the current transform
  /// @param {Number} x x position of the cursor
  /// @param {Number} y y position of the cursor
  /// @return {Boolean} true if the action/event modified the object
  ControlActionHandler? mouseDownHandler;

  /// The control mouseUpHandler, provide one to handle an effect on mouse up.
  /// @param {Event} eventData the native mouse event
  /// @param {Transform} transformData properties of the current transform
  /// @param {Number} x x position of the cursor
  /// @param {Number} y y position of the cursor
  /// @return {Boolean} true if the action/event modified the object
  ControlActionHandler? mouseUpHandler;

  /// See [defaultShouldActivate].
  late ControlShouldActivate shouldActivate = defaultShouldActivate;

  /// See [defaultGetActionHandler].
  late ControlGetActionHandler getActionHandler = defaultGetActionHandler;

  /// See [defaultGetMouseDownHandler].
  late ControlGetMouseHandler getMouseDownHandler = defaultGetMouseDownHandler;

  /// See [defaultGetMouseUpHandler].
  late ControlGetMouseHandler getMouseUpHandler = defaultGetMouseUpHandler;

  /// See [defaultCursorStyleHandler].
  late ControlCursorCallback<String> cursorStyleHandler =
      defaultCursorStyleHandler;

  /// See [defaultGetActionName].
  late ControlCallback<String> getActionName = defaultGetActionName;

  /// See [defaultGetVisibility].
  late ControlGetVisibility getVisibility = defaultGetVisibility;

  /// See [defaultPositionHandler].
  late ControlPositionHandler positionHandler = defaultPositionHandler;

  /// See [defaultRender].
  late ControlRenderFunction render = defaultRender;

  // ---- dynamic property access ---------------------------------------------

  /// TS `Object.assign(this, options)`.
  void assign(Map<String, dynamic>? options) {
    if (options == null) return;
    // PORT NOTE (perf): key loop instead of a `setProperty` tear-off.
    for (final key in options.keys) {
      setProperty(key, options[key]);
    }
  }

  /// TS `this[key]`.
  Object? getProperty(String key) {
    switch (key) {
      case 'visible':
        return visible;
      case 'actionName':
        return actionName;
      case 'angle':
        return angle;
      case 'x':
        return x;
      case 'y':
        return y;
      case 'offsetX':
        return offsetX;
      case 'offsetY':
        return offsetY;
      case 'sizeX':
        return sizeX;
      case 'sizeY':
        return sizeY;
      case 'touchSizeX':
        return touchSizeX;
      case 'touchSizeY':
        return touchSizeY;
      case 'cursorStyle':
        return cursorStyle;
      case 'withConnection':
        return withConnection;
      case 'transformAnchorPoint':
        return transformAnchorPoint;
      case 'actionHandler':
        return actionHandler;
      case 'mouseDownHandler':
        return mouseDownHandler;
      case 'mouseUpHandler':
        return mouseUpHandler;
      case 'shouldActivate':
        return shouldActivate;
      case 'getActionHandler':
        return getActionHandler;
      case 'getMouseDownHandler':
        return getMouseDownHandler;
      case 'getMouseUpHandler':
        return getMouseUpHandler;
      case 'cursorStyleHandler':
        return cursorStyleHandler;
      case 'getActionName':
        return getActionName;
      case 'getVisibility':
        return getVisibility;
      case 'positionHandler':
        return positionHandler;
      case 'render':
        return render;
      default:
        return extraProperties[key];
    }
  }

  /// TS `this[key] = value`. Function values written with the control as
  /// first parameter (`...WithThis` typedefs) are bound to this control.
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'visible':
        visible = identical(value, true);
        break;
      case 'actionName':
        actionName = value as String;
        break;
      case 'angle':
        angle = _toDouble(value);
        break;
      case 'x':
        x = _toDouble(value);
        break;
      case 'y':
        y = _toDouble(value);
        break;
      case 'offsetX':
        offsetX = _toDouble(value);
        break;
      case 'offsetY':
        offsetY = _toDouble(value);
        break;
      case 'sizeX':
        sizeX = _toDouble(value);
        break;
      case 'sizeY':
        sizeY = _toDouble(value);
        break;
      case 'touchSizeX':
        touchSizeX = _toDouble(value);
        break;
      case 'touchSizeY':
        touchSizeY = _toDouble(value);
        break;
      case 'cursorStyle':
        cursorStyle = value as String;
        break;
      case 'withConnection':
        withConnection = identical(value, true);
        break;
      case 'transformAnchorPoint':
        if (value is TOriginXY?) {
          transformAnchorPoint = value;
        } else if (value is Point) {
          transformAnchorPoint = TOriginXY(x: value.x, y: value.y);
        } else if (value is Map) {
          transformAnchorPoint =
              TOriginXY(x: value['x'] as Object, y: value['y'] as Object);
        }
        break;
      case 'actionHandler':
        if (value is TransformActionHandlerWithThis) {
          actionHandler = (e, t, x, y) => value(this, e, t, x, y);
        } else {
          actionHandler = value as TransformActionHandler?;
        }
        break;
      case 'mouseDownHandler':
        mouseDownHandler = _bindControlActionHandler(value);
        break;
      case 'mouseUpHandler':
        mouseUpHandler = _bindControlActionHandler(value);
        break;
      case 'shouldActivate':
        shouldActivate = value as ControlShouldActivate;
        break;
      case 'getActionHandler':
        getActionHandler = value as ControlGetActionHandler;
        break;
      case 'getMouseDownHandler':
        getMouseDownHandler = value as ControlGetMouseHandler;
        break;
      case 'getMouseUpHandler':
        getMouseUpHandler = value as ControlGetMouseHandler;
        break;
      case 'cursorStyleHandler':
        cursorStyleHandler = value as ControlCursorCallback<String>;
        break;
      case 'getActionName':
        getActionName = value as ControlCallback<String>;
        break;
      case 'getVisibility':
        getVisibility = value as ControlGetVisibility;
        break;
      case 'positionHandler':
        if (value is ControlPositionHandlerWithThis) {
          positionHandler = (dim, finalMatrix, fabricObject, currentControl) =>
              value(this, dim, finalMatrix, fabricObject, currentControl);
        } else {
          positionHandler = value as ControlPositionHandler;
        }
        break;
      case 'render':
        if (value is ControlRendererWithThis) {
          render = (ctx, left, top, styleOverride, fabricObject) =>
              value(this, ctx, left, top, styleOverride ?? {}, fabricObject);
        } else if (value is ControlRenderFunction) {
          render = value;
        } else {
          final fn = value as ControlRenderer;
          render = (ctx, left, top, styleOverride, fabricObject) =>
              fn(ctx, left, top, styleOverride ?? {}, fabricObject);
        }
        break;
      default:
        extraProperties[key] = value;
    }
  }

  ControlActionHandler? _bindControlActionHandler(Object? value) {
    if (value is ControlActionHandlerWithThis) {
      return (e, t, x, y) => value(this, e, t, x, y);
    }
    return value as ControlActionHandler?;
  }

  static double _toDouble(Object? value) =>
      value is num ? value.toDouble() : double.parse(value.toString());

  // ---- methods -------------------------------------------------------------

  TOriginXY getTransformAnchorPoint() {
    return
        // return the control transformAnchorPoint
        transformAnchorPoint ??
            // otherwise will return the opposite origin of where the control is located.
            TOriginXY(x: -x + 0.5, y: -y + 0.5);
  }

  /// Default implementation of [shouldActivate].
  bool defaultShouldActivate(
    String controlKey,
    FabricObject fabricObject,
    Point pointer,
    TCornerPoint corners,
  ) {
    // TODO: locking logic can be handled here instead of in the control handler logic
    final canvas = fabricObject.canvas;
    return canvas is Canvas &&
        identical(canvas.getActiveObject(), fabricObject) &&
        fabricObject.isControlVisible(controlKey) &&
        Intersection.isPointInPolygon(
            pointer, [corners.tl, corners.tr, corners.br, corners.bl]);
  }

  /// Returns control actionHandler
  /// @param {Event} eventData the native mouse event
  /// @param {FabricObject} fabricObject on which the control is displayed
  /// @param {Control} control control for which the action handler is being asked
  /// @return {Function} the action handler
  TransformActionHandler? defaultGetActionHandler(
    TPointerEvent eventData,
    FabricObject fabricObject,
    Control control,
  ) {
    return actionHandler;
  }

  /// Returns control mouseDown handler
  /// @param {Event} eventData the native mouse event
  /// @param {FabricObject} fabricObject on which the control is displayed
  /// @param {Control} control control for which the action handler is being asked
  /// @return {Function} the action handler
  ControlActionHandler? defaultGetMouseDownHandler(
    TPointerEvent eventData,
    FabricObject fabricObject,
    Control control,
  ) {
    return mouseDownHandler;
  }

  /// Returns control mouseUp handler.
  /// During actions the fabricObject or the control can be of different obj
  /// @param {Event} eventData the native mouse event
  /// @param {FabricObject} fabricObject on which the control is displayed
  /// @param {Control} control control for which the action handler is being asked
  /// @return {Function} the action handler
  ControlActionHandler? defaultGetMouseUpHandler(
    TPointerEvent eventData,
    FabricObject fabricObject,
    Control control,
  ) {
    return mouseUpHandler;
  }

  /// Returns control cursorStyle for css using cursorStyle. If you need a more elaborate
  /// function you can pass one in the constructor
  /// the cursorStyle property
  /// @param {Event} eventData the native mouse event
  /// @param {Control} control the current control ( likely this)
  /// @param {FabricObject} object on which the control is displayed
  /// @return {String}
  String defaultCursorStyleHandler(
    TPointerEvent eventData,
    Control control,
    FabricObject fabricObject,
    TOCoord coord,
  ) {
    return control.cursorStyle;
  }

  /// Returns the action name. The basic implementation just return the actionName property.
  /// @param {Event} eventData the native mouse event
  /// @param {Control} control the current control ( likely this)
  /// @param {FabricObject} object on which the control is displayed
  /// @return {String}
  String defaultGetActionName(
    TPointerEvent eventData,
    Control control,
    FabricObject fabricObject,
  ) {
    return control.actionName;
  }

  /// Returns controls visibility
  /// @param {FabricObject} object on which the control is displayed
  /// @param {String} controlKey key where the control is memorized on the
  /// @return {Boolean}
  bool defaultGetVisibility(FabricObject fabricObject, String controlKey) {
    return fabricObject.$controlsVisibility?[controlKey] ?? visible;
  }

  /// Sets controls visibility
  /// @param {Boolean} visibility for the object
  /// @return {Void}
  void setVisibility(bool visibility,
      [String? name, FabricObject? fabricObject]) {
    visible = visibility;
  }

  /// Default implementation of [positionHandler].
  Point defaultPositionHandler(
    Point dim,
    TMat2D finalMatrix,
    FabricObject fabricObject,
    Control currentControl,
  ) {
    return Point(
      x * dim.x + offsetX,
      y * dim.y + offsetY,
    ).transform(finalMatrix);
  }

  /// Returns the coords for this control based on object values.
  /// @param {Number} objectAngle angle from the fabric object holding the control
  /// @param {Number} objectCornerSize cornerSize from the fabric object holding the control (or touchCornerSize if
  ///   isTouch is true)
  /// @param {Number} centerX x coordinate where the control center should be
  /// @param {Number} centerY y coordinate where the control center should be
  /// @param {boolean} isTouch true if touch corner, false if normal corner
  TCornerPoint calcCornerCoords(
    TDegree angle,
    double objectCornerSize,
    double centerX,
    double centerY,
    bool isTouch,
    FabricObject fabricObject,
  ) {
    final sx = isTouch ? touchSizeX : sizeX;
    final sy = isTouch ? touchSizeY : sizeY;
    // PERF: `multiplyTransformMatrixArray([T, R, S])` for matrices just
    // created (see multiplyFreshTransformMatrices3) and the 4
    // `Point(±0.5, ±0.5).transform(t)` computed with the entries read once
    // (same operations, same order).
    final t = multiplyFreshTransformMatrices3(
      createTranslateMatrix(centerX, centerY),
      createRotateMatrix(TComposeMatrixArgs(angle: angle)),
      createScaleMatrix(
        _jsOr(sx, objectCornerSize),
        _jsOr(sy, objectCornerSize),
      ),
    );
    final t0 = t[0], t1 = t[1], t2 = t[2], t3 = t[3], t4 = t[4], t5 = t[5];
    return TCornerPoint(
      tl: Point(t0 * -0.5 + t2 * -0.5 + t4, t1 * -0.5 + t3 * -0.5 + t5),
      tr: Point(t0 * 0.5 + t2 * -0.5 + t4, t1 * 0.5 + t3 * -0.5 + t5),
      br: Point(t0 * 0.5 + t2 * 0.5 + t4, t1 * 0.5 + t3 * 0.5 + t5),
      bl: Point(t0 * -0.5 + t2 * 0.5 + t4, t1 * -0.5 + t3 * 0.5 + t5),
    );
  }

  /// JS `a || b` for numbers (0 and NaN are falsy).
  static double _jsOr(double a, double b) => (a == 0 || a.isNaN) ? b : a;

  /// This is an helper method to prepare the canvas to render a control
  /// It detectes common control properties and sets the correct fill and
  /// stroke styles on the context. It does not execute translations or
  /// rotations since different controls need differnt combination of these.
  ControlCommonRenderProps commonRenderProps(
    web.CanvasRenderingContext2D ctx,
    double left,
    double top,
    FabricObject fabricObject, [
    ControlRenderingStyleOverride? styleOverride,
  ]) {
    styleOverride ??= const {};
    final cornerSize = styleOverride['cornerSize'] as num?,
        cornerColor = styleOverride['cornerColor'] as String?,
        transparentCorners = styleOverride['transparentCorners'] as bool?,
        cornerStrokeColor = styleOverride['cornerStrokeColor'] as String?;
    final sizeFromProps = (cornerSize == null || cornerSize == 0)
            ? fabricObject.cornerSize
            : cornerSize.toDouble(),
        xSize = _jsOr(sizeX, sizeFromProps),
        ySize = _jsOr(sizeY, sizeFromProps),
        transparent = transparentCorners ?? fabricObject.transparentCorners,
        opName = transparent ? STROKE : FILL,
        strokeColor = (cornerStrokeColor == null || cornerStrokeColor.isEmpty)
            ? fabricObject.cornerStrokeColor
            : cornerStrokeColor,
        stroke = !transparent && strokeColor.isNotEmpty;
    final fill = (cornerColor == null || cornerColor.isEmpty)
        ? fabricObject.cornerColor
        : cornerColor;
    ctx.fillStyle = fill.toJS;
    ctx.strokeStyle = strokeColor.toJS;
    ctx.translate(left, top);
    //  angle is relative to canvas plane
    ctx.rotate(degreesToRadians(fabricObject.getTotalAngle()));
    return ControlCommonRenderProps(
      stroke: stroke,
      xSize: xSize,
      ySize: ySize,
      transparentCorners: transparent,
      opName: opName,
    );
  }

  /// Render function for the control.
  /// When this function runs the context is unscaled. unrotate. Just retina scaled.
  /// all the functions will have to translate to the point left,top before starting Drawing
  /// if they want to draw a control where the position is detected.
  /// left and top are the result of the positionHandler function
  /// @param {RenderingContext2D} ctx the context where the control will be drawn
  /// @param {Number} left position of the canvas where we are about to render the control.
  /// @param {Number} top position of the canvas where we are about to render the control.
  /// @param {Object} styleOverride
  /// @param {FabricObject} fabricObject the object where the control is about to be rendered
  void defaultRender(
    web.CanvasRenderingContext2D ctx,
    double left,
    double top,
    ControlRenderingStyleOverride? styleOverride,
    FabricObject fabricObject,
  ) {
    styleOverride = styleOverride ?? <String, dynamic>{};
    final cornerStyle = styleOverride['cornerStyle'] as String?;
    switch ((cornerStyle == null || cornerStyle.isEmpty)
        ? fabricObject.cornerStyle
        : cornerStyle) {
      case 'circle':
        renderCircleControl(this, ctx, left, top, styleOverride, fabricObject);
        break;
      default:
        renderSquareControl(this, ctx, left, top, styleOverride, fabricObject);
    }
  }
}
