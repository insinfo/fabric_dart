// Port of fabric.js `src/shapes/Object/InteractiveObject.ts`.
//
// PORT NOTES:
// * `TStyleOverride` / `ControlRenderingStyleOverride` are
//   `Map<String, dynamic>` (as in controls/control_rendering.dart).
// * `onSelect` / `onDeselect` options (`{ e?, object? }`) are
//   `Map<String, dynamic>`.
// * `oCoords` is initialized to an empty map (TS: `undefined` until the first
//   `setCoords` with a canvas).

import 'dart:js_interop';

import 'package:web/web.dart' as web;

import '../../canvas/canvas.dart';
import '../../common_methods.dart';
import '../../constants.dart';
import '../../controls/common_controls.dart';
import '../../controls/control.dart';
import '../../controls/control_rendering.dart';
import '../../event_type_defs.dart';
import '../../point.dart';
import '../../typedefs.dart';
import '../../util/misc/matrix.dart';
import '../../util/misc/object_transforms.dart';
import '../../util/misc/radians_degrees_conversion.dart';
import 'default_values.dart' as dv;
import 'fabric_object.dart';
import 'object.dart';

/// TS: `type TOCoord = Point & { corner: TCornerPoint; touchCorner: TCornerPoint }`
class TOCoord extends Point {
  TOCoord(
    super.x,
    super.y, {
    required this.corner,
    required this.touchCorner,
  });

  TCornerPoint corner;
  TCornerPoint touchCorner;
}

/// TS: `type TControlSet = Record<string, Control>`
typedef TControlSet = Map<String, Control>;

/// TS: `Partial<Pick<InteractiveFabricObject, 'borderColor' | 'borderDashArray'>>`
typedef TBorderRenderingStyleOverride = Map<String, dynamic>;

/// TS: `ControlRenderingStyleOverride & TBorderRenderingStyleOverride &
/// Partial<Pick<InteractiveFabricObject, 'hasBorders' | 'hasControls'> &
/// { forActiveSelection: boolean }>`
typedef TStyleOverride = Map<String, dynamic>;

/// TS: `{ key: string; control: Control; coord: TOCoord }`
class TActiveControl {
  TActiveControl({required this.key, required this.control, this.coord});

  String key;
  Control control;
  TOCoord? coord;
}

class InteractiveFabricObject extends BaseFabricObject {
  bool noScaleCache = true;

  double? snapAngle;
  double? snapThreshold;

  bool lockMovementX = false;
  bool lockMovementY = false;
  bool lockRotation = false;
  bool lockScalingX = false;
  bool lockScalingY = false;
  bool lockSkewingX = false;
  bool lockSkewingY = false;
  bool lockScalingFlip = false;

  double cornerSize = 13;
  double touchCornerSize = 24;
  bool transparentCorners = true;
  String cornerColor = 'rgb(178,204,255)';
  String cornerStrokeColor = '';

  /// 'rect' | 'circle'
  String cornerStyle = 'rect';
  List<double>? cornerDashArray;
  bool hasControls = true;

  String borderColor = 'rgb(178,204,255)';
  List<double>? borderDashArray;
  double borderOpacityWhenMoving = 0.4;
  double borderScaleFactor = 1;
  bool hasBorders = true;
  String selectionBackgroundColor = '';

  bool selectable = true;
  bool evented = true;
  bool perPixelTargetFind = false;

  /// 'down' | 'up'
  String activeOn = 'down';

  String? hoverCursor;
  String? moveCursor;

  /// The object's controls' position in viewport coordinates
  /// Calculated by {@link Control#positionHandler} and {@link Control#calcCornerCoords}, depending on {@link padding}.
  /// `corner/touchCorner` describe the 4 points forming the interactive area of the corner.
  /// Used to draw and locate controls.
  Map<String, TOCoord> oCoords = <String, TOCoord>{};

  /// keeps the value of the last hovered corner during mouse move.
  /// 0 is no corner, or 'mt', 'ml', 'mtr' etc..
  /// It should be private, but there is no harm in using it as
  /// a read-only property.
  /// this isn't cleaned automatically. Non selected objects may have wrong values
  /// @type [string]
  String? $$corner;

  /// a map of control visibility for this object.
  /// this was left when controls were introduced to not break the api too much
  /// this takes priority over the generic control visibility
  Map<String, bool>? $controlsVisibility;

  /// holds the controls for the object.
  /// controls are added by default_controls.js
  TControlSet controls = <String, Control>{};

  /// internal boolean to signal the code that the object is
  /// part of the move action.
  bool? isMoving;

  /// A boolean used from the gesture module to keep tracking of a scaling
  /// action when there is no scaling transform in place.
  /// This is an edge case and is used twice in all codebase.
  /// Probably added to keep track of some performance issues
  /// @TODO use git blame to investigate why it was added
  /// DON'T USE IT. WE WILL TRY TO REMOVE IT
  bool? $scaling;

  static Map<String, dynamic> ownDefaults = dv.interactiveObjectDefaultValues;

  @override
  Map<String, dynamic> get constructorOwnDefaults =>
      InteractiveFabricObject.ownDefaults;

  static Map<String, dynamic> getDefaults() {
    return <String, dynamic>{
      ...BaseFabricObject.getDefaults(),
      ...InteractiveFabricObject.ownDefaults,
    };
  }

  @override
  Map<String, dynamic> constructorGetDefaults() =>
      InteractiveFabricObject.getDefaults();

  /// Constructor
  /// @param {Object} [options] Options object
  InteractiveFabricObject([Map<String, dynamic>? options]) : super() {
    assign(constructorCreateControls());
    assign(InteractiveFabricObject.ownDefaults);
    setOptions(options);
  }

  /// Creates the default control object.
  /// If you prefer to have on instance of controls shared among all objects
  /// make this function return an empty object and add controls to the ownDefaults
  /// @param {Object} [options] Options object
  static Map<String, dynamic> createControls() {
    return <String, dynamic>{'controls': createObjectDefaultControls()};
  }

  /// TS: `(this.constructor as typeof InteractiveFabricObject).createControls()`
  Map<String, dynamic> constructorCreateControls() =>
      InteractiveFabricObject.createControls();

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'noScaleCache':
        return noScaleCache;
      case 'snapAngle':
        return snapAngle;
      case 'snapThreshold':
        return snapThreshold;
      case 'lockMovementX':
        return lockMovementX;
      case 'lockMovementY':
        return lockMovementY;
      case 'lockRotation':
        return lockRotation;
      case 'lockScalingX':
        return lockScalingX;
      case 'lockScalingY':
        return lockScalingY;
      case 'lockSkewingX':
        return lockSkewingX;
      case 'lockSkewingY':
        return lockSkewingY;
      case 'lockScalingFlip':
        return lockScalingFlip;
      case 'cornerSize':
        return cornerSize;
      case 'touchCornerSize':
        return touchCornerSize;
      case 'transparentCorners':
        return transparentCorners;
      case 'cornerColor':
        return cornerColor;
      case 'cornerStrokeColor':
        return cornerStrokeColor;
      case 'cornerStyle':
        return cornerStyle;
      case 'cornerDashArray':
        return cornerDashArray;
      case 'hasControls':
        return hasControls;
      case 'borderColor':
        return borderColor;
      case 'borderDashArray':
        return borderDashArray;
      case 'borderOpacityWhenMoving':
        return borderOpacityWhenMoving;
      case 'borderScaleFactor':
        return borderScaleFactor;
      case 'hasBorders':
        return hasBorders;
      case 'selectionBackgroundColor':
        return selectionBackgroundColor;
      case 'selectable':
        return selectable;
      case 'evented':
        return evented;
      case 'perPixelTargetFind':
        return perPixelTargetFind;
      case 'activeOn':
        return activeOn;
      case 'hoverCursor':
        return hoverCursor;
      case 'moveCursor':
        return moveCursor;
      case 'oCoords':
        return oCoords;
      case '__corner':
        return $$corner;
      case '_controlsVisibility':
        return $controlsVisibility;
      case 'controls':
        return controls;
      case 'isMoving':
        return isMoving;
      case '_scaling':
        return $scaling;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'noScaleCache':
        noScaleCache = identical(value, true);
        break;
      case 'snapAngle':
        snapAngle = toDoubleOrNull(value);
        break;
      case 'snapThreshold':
        snapThreshold = toDoubleOrNull(value);
        break;
      case 'lockMovementX':
        lockMovementX = identical(value, true);
        break;
      case 'lockMovementY':
        lockMovementY = identical(value, true);
        break;
      case 'lockRotation':
        lockRotation = identical(value, true);
        break;
      case 'lockScalingX':
        lockScalingX = identical(value, true);
        break;
      case 'lockScalingY':
        lockScalingY = identical(value, true);
        break;
      case 'lockSkewingX':
        lockSkewingX = identical(value, true);
        break;
      case 'lockSkewingY':
        lockSkewingY = identical(value, true);
        break;
      case 'lockScalingFlip':
        lockScalingFlip = identical(value, true);
        break;
      case 'cornerSize':
        cornerSize = toDouble(value);
        break;
      case 'touchCornerSize':
        touchCornerSize = toDouble(value);
        break;
      case 'transparentCorners':
        transparentCorners = identical(value, true);
        break;
      case 'cornerColor':
        cornerColor = (value ?? '') as String;
        break;
      case 'cornerStrokeColor':
        cornerStrokeColor = (value ?? '') as String;
        break;
      case 'cornerStyle':
        cornerStyle = (value ?? 'rect') as String;
        break;
      case 'cornerDashArray':
        cornerDashArray = toDoubleListOrNull(value);
        break;
      case 'hasControls':
        hasControls = identical(value, true);
        break;
      case 'borderColor':
        borderColor = (value ?? '') as String;
        break;
      case 'borderDashArray':
        borderDashArray = toDoubleListOrNull(value);
        break;
      case 'borderOpacityWhenMoving':
        borderOpacityWhenMoving = toDouble(value);
        break;
      case 'borderScaleFactor':
        borderScaleFactor = toDouble(value);
        break;
      case 'hasBorders':
        hasBorders = identical(value, true);
        break;
      case 'selectionBackgroundColor':
        selectionBackgroundColor = (value ?? '') as String;
        break;
      case 'selectable':
        selectable = identical(value, true);
        break;
      case 'evented':
        evented = identical(value, true);
        break;
      case 'perPixelTargetFind':
        perPixelTargetFind = identical(value, true);
        break;
      case 'activeOn':
        activeOn = (value ?? 'down') as String;
        break;
      case 'hoverCursor':
        hoverCursor = value as String?;
        break;
      case 'moveCursor':
        moveCursor = value as String?;
        break;
      case 'oCoords':
        oCoords = value == null
            ? <String, TOCoord>{}
            : Map<String, TOCoord>.from(value as Map);
        break;
      case '__corner':
        $$corner = value as String?;
        break;
      case '_controlsVisibility':
        $controlsVisibility =
            value == null ? null : Map<String, bool>.from(value as Map);
        break;
      case 'controls':
        // TS assigns the very same object (controls can be shared).
        controls = value == null
            ? <String, Control>{}
            : value is Map<String, Control>
                ? value
                : Map<String, Control>.from(value as Map);
        break;
      case 'isMoving':
        isMoving = value as bool?;
        break;
      case '_scaling':
        $scaling = value as bool?;
        break;
      default:
        super.setProperty(key, value);
    }
  }

  static const Set<String> _ownKeys = <String>{
    'noScaleCache',
    'snapAngle',
    'snapThreshold',
    'lockMovementX',
    'lockMovementY',
    'lockRotation',
    'lockScalingX',
    'lockScalingY',
    'lockSkewingX',
    'lockSkewingY',
    'lockScalingFlip',
    'cornerSize',
    'touchCornerSize',
    'transparentCorners',
    'cornerColor',
    'cornerStrokeColor',
    'cornerStyle',
    'cornerDashArray',
    'hasControls',
    'borderColor',
    'borderDashArray',
    'borderOpacityWhenMoving',
    'borderScaleFactor',
    'hasBorders',
    'selectionBackgroundColor',
    'selectable',
    'evented',
    'perPixelTargetFind',
    'activeOn',
    'hoverCursor',
    'moveCursor',
    'oCoords',
    '__corner',
    '_controlsVisibility',
    'controls',
    'isMoving',
    '_scaling',
  };

  @override
  bool hasProperty(String key) =>
      _ownKeys.contains(key) || super.hasProperty(key);

  /// Update width and height of the canvas for cache
  /// returns true or false if canvas needed resize.
  /// @private
  /// @return {Boolean} true if the canvas has been resized
  @override
  bool $updateCacheCanvas() {
    final targetCanvas = canvas;
    if (noScaleCache &&
        targetCanvas is Canvas &&
        targetCanvas.$currentTransform != null) {
      final transform = targetCanvas.$currentTransform!,
          target = transform.target,
          action = transform.action;
      if (identical(this, target) &&
          action != null &&
          action.isNotEmpty &&
          action.startsWith(SCALE)) {
        return false;
      }
    }
    return super.$updateCacheCanvas();
  }

  TActiveControl? getActiveControl() {
    final key = $$corner;
    return key != null && key.isNotEmpty
        ? TActiveControl(
            key: key,
            control: controls[key]!,
            coord: oCoords[key],
          )
        : null;
  }

  /// Determines which corner is under the mouse cursor, represented by `pointer`.
  /// This function returns a corner only if the object is the active one.
  /// This is done to avoid selecting corner of non active object and activating transformations
  /// rather than drag action. The default behavior of fabricJS is that if you want to transform
  /// an object, first you select it to show the control set
  /// @private
  /// @param {Object} pointer The pointer indicating the mouse position
  /// @param {boolean} forTouch indicates if we are looking for interaction area with a touch action
  /// @return {String|Boolean} corner code (tl, tr, bl, br, etc.), or 0 if nothing is found.
  TActiveControl? findControl(Point pointer, [bool forTouch = false]) {
    if (!hasControls || canvas == null) {
      return null;
    }

    $$corner = null;
    final cornerEntries = oCoords.entries.toList();
    for (var i = cornerEntries.length - 1; i >= 0; i--) {
      final key = cornerEntries[i].key, corner = cornerEntries[i].value;
      final control = controls[key]!;

      if (control.shouldActivate(
        key,
        this as FabricObject,
        pointer,
        forTouch ? corner.touchCorner : corner.corner,
      )) {
        // this.canvas.contextTop.fillRect(pointer.x - 1, pointer.y - 1, 2, 2);
        $$corner = key;

        return TActiveControl(key: key, control: control, coord: oCoords[key]);
      }
    }

    return null;
  }

  /// Calculates the coordinates of the center of each control plus the corners of the control itself
  /// This basically just delegates to each control positionHandler
  /// WARNING: changing what is passed to positionHandler is a breaking change, since position handler
  /// is a public api and should be done just if extremely necessary
  /// @return {Record<string, TOCoord>}
  Map<String, TOCoord> calcOCoords() {
    final vpt = getViewportTransform(),
        vptScaleX = calcPlaneZoom(vpt),
        vptScaleY = calcPlaneScaleY(vpt),
        center = getCenterPoint(),
        tMatrix = createTranslateMatrix(center.x, center.y),
        rMatrix = createRotateMatrix(TComposeMatrixArgs(
          angle: getTotalAngle() - (group != null && flipX ? 180 : 0),
        )),
        positionMatrix = multiplyTransformMatrices(tMatrix, rMatrix),
        startMatrix = multiplyTransformMatrices(vpt, positionMatrix),
        finalMatrix = multiplyTransformMatrices(startMatrix, <double>[
          1 / vptScaleX,
          0,
          0,
          1 / vptScaleY,
          0,
          0,
        ]),
        transformOptions =
            group != null ? qrDecompose(calcTransformMatrix()) : null;
    // decomposing could bring negative scaling and `_calculateCurrentDimensions` can't take it
    if (transformOptions != null) {
      transformOptions.scaleX = transformOptions.scaleX.abs();
      transformOptions.scaleY = transformOptions.scaleY.abs();
    }
    final dim = $calculateCurrentDimensions(transformOptions?.toMap()),
        coords = <String, TOCoord>{};

    forEachControl((control, key, fabricObject) {
      final position = control.positionHandler(
          dim, finalMatrix, this as FabricObject, control);
      // coords[key] are sometimes used as points. Those are points to which we add
      // the property corner and touchCorner from `_calcCornerCoords`.
      // don't remove this assign for an object spread.
      final cornerCoords = _calcCornerCoords(control, position);
      coords[key] = TOCoord(
        position.x,
        position.y,
        corner: cornerCoords.corner,
        touchCorner: cornerCoords.touchCorner,
      );
    });

    // debug code
    /*
      const canvas = this.canvas;
      setTimeout(function () {
      if (!canvas) return;
        canvas.contextTop.clearRect(0, 0, 700, 700);
        canvas.contextTop.fillStyle = 'green';
        Object.keys(coords).forEach(function(key) {
          const control = coords[key];
          canvas.contextTop.fillRect(control.x, control.y, 3, 3);
        });
      } 50);
    */
    return coords;
  }

  /// Sets the coordinates that determine the interaction area of each control
  /// note: if we would switch to ROUND corner area, all of this would disappear.
  /// everything would resolve to a single point and a pythagorean theorem for the distance
  /// @todo evaluate simplification of code switching to circle interaction area at runtime
  /// @private
  ({TCornerPoint corner, TCornerPoint touchCorner}) _calcCornerCoords(
      Control control, Point position) {
    final angle = getTotalAngle();
    final corner = control.calcCornerCoords(
      angle,
      cornerSize,
      position.x,
      position.y,
      false,
      this as FabricObject,
    );
    final touchCorner = control.calcCornerCoords(
      angle,
      touchCornerSize,
      position.x,
      position.y,
      true,
      this as FabricObject,
    );
    return (corner: corner, touchCorner: touchCorner);
  }

  /// @override set controls' coordinates as well
  /// See {@link https://github.com/fabricjs/fabric.js/wiki/When-to-call-setCoords} and {@link https://fabric5.fabricjs.com/fabric-gotchas}
  /// @return {void}
  @override
  void setCoords() {
    super.setCoords();
    if (canvas != null) {
      oCoords = calcOCoords();
    }
  }

  /// Calls a function for each control. The function gets called,
  /// with the control, the control's key and the object that is calling the iterator
  /// @param {Function} fn function to iterate over the controls over
  void forEachControl(
    void Function(
      Control control,
      String key,
      InteractiveFabricObject fabricObject,
    ) fn,
  ) {
    for (final i in controls.keys.toList()) {
      fn(controls[i]!, i, this);
    }
  }

  /// Draws a colored layer behind the object, inside its selection borders.
  /// Requires public options: padding, selectionBackgroundColor
  /// this function is called when the context is transformed
  /// has checks to be skipped when the object is on a staticCanvas
  /// @todo evaluate if make this disappear in favor of a pre-render hook for objects
  /// this was added by Andrea Bogazzi to make possible some feature for work reasons
  /// it seemed a good option, now is an edge case
  /// @param {CanvasRenderingContext2D} ctx Context to draw on
  @override
  void drawSelectionBackground(web.CanvasRenderingContext2D ctx) {
    final canvas = this.canvas;
    if (selectionBackgroundColor.isEmpty ||
        (canvas != null &&
            (canvas is! Canvas || !identical(canvas.$activeObject, this)))) {
      return;
    }
    ctx.save();
    final center = getRelativeCenterPoint(),
        wh = $calculateCurrentDimensions(),
        vpt = getViewportTransform();
    ctx.translate(center.x, center.y);
    ctx.scale(1 / vpt[0], 1 / vpt[3]);
    ctx.rotate(degreesToRadians(angle));
    ctx.fillStyle = selectionBackgroundColor.toJS;
    ctx.fillRect(-wh.x / 2, -wh.y / 2, wh.x, wh.y);
    ctx.restore();
  }

  /// @public override this function in order to customize the drawing of the control box, e.g. rounded corners, different border style.
  /// @param {CanvasRenderingContext2D} ctx ctx is rotated and translated so that (0,0) is at object's center
  /// @param {Point} size the control box size used
  void strokeBorders(web.CanvasRenderingContext2D ctx, Point size) {
    ctx.strokeRect(-size.x / 2, -size.y / 2, size.x, size.y);
  }

  /// @private
  /// @param {CanvasRenderingContext2D} ctx Context to draw on
  /// @param {Point} size
  /// @param {TStyleOverride} styleOverride object to override the object style
  void $drawBorders(
    web.CanvasRenderingContext2D ctx,
    Point size, [
    TStyleOverride? styleOverride,
  ]) {
    final options = <String, dynamic>{
      'hasControls': hasControls,
      'borderColor': borderColor,
      'borderDashArray': borderDashArray,
      ...?styleOverride,
    };
    ctx.save();
    ctx.strokeStyle = ((options['borderColor'] ?? '') as String).toJS;
    $setLineDash(ctx, toDoubleListOrNull(options['borderDashArray']));
    strokeBorders(ctx, size);
    if (options['hasControls'] == true) {
      drawControlsConnectingLines(ctx, size);
    }
    ctx.restore();
  }

  /// Renders controls and borders for the object
  /// the context here is not transformed
  /// @todo move to interactivity
  /// @param {CanvasRenderingContext2D} ctx Context to render on
  /// @param {TStyleOverride} [styleOverride] properties to override the object style
  void $renderControls(
    web.CanvasRenderingContext2D ctx, [
    TStyleOverride? styleOverride,
  ]) {
    styleOverride ??= <String, dynamic>{};
    final styleOptions = <String, dynamic>{
      'hasBorders': hasBorders,
      'hasControls': hasControls,
      ...styleOverride,
    };
    final vpt = getViewportTransform(),
        shouldDrawBorders = styleOptions['hasBorders'] == true,
        shouldDrawControls = styleOptions['hasControls'] == true;
    final matrix = multiplyTransformMatrices(vpt, calcTransformMatrix());
    final options = qrDecompose(matrix);
    ctx.save();
    ctx.translate(options.translateX, options.translateY);
    ctx.lineWidth = borderScaleFactor; // 1 * this.borderScaleFactor;
    // since interactive groups have been introduced, an object could be inside a group and needing controls
    // the following equality check `this.group === this.parent` covers:
    // object without a group ( undefined === undefined )
    // object inside a group
    // excludes object inside a group but multi selected since group and parent will differ in value
    if (identical(group, parent)) {
      ctx.globalAlpha = isMoving == true ? borderOpacityWhenMoving : 1;
    }
    if (flipX) {
      options.angle -= 180;
    }
    final vptAngle = calcPlaneRotation(vpt);
    ctx.rotate(
      group != null
          ? degreesToRadians(options.angle)
          : degreesToRadians(angle) + vptAngle,
    );
    if (shouldDrawBorders) drawBorders(ctx, options, styleOverride);
    if (shouldDrawControls) drawControls(ctx, styleOverride);
    ctx.restore();
  }

  /// Draws borders of an object's bounding box.
  /// Requires public properties: width, height
  /// Requires public options: padding, borderColor
  /// @param {CanvasRenderingContext2D} ctx Context to draw on
  /// @param {object} options object representing current object parameters
  /// @param {TStyleOverride} [styleOverride] object to override the object style
  void drawBorders(
    web.CanvasRenderingContext2D ctx,
    TQrDecomposeOut options, [
    TStyleOverride? styleOverride,
  ]) {
    Point size;
    if ((styleOverride != null &&
            styleOverride['forActiveSelection'] == true) ||
        group != null) {
      final bbox = sizeAfterTransform(
            width,
            height,
            calcDimensionsMatrix(options),
          ),
          stroke = isStrokeAccountedForInDimensions()
              ? ZERO
              : (strokeUniform
                      ? Point()
                          .scalarAdd(canvas != null ? canvas!.getZoom() : 1)
                      : // this is extremely confusing. options comes from the upper function
                      // and is the qrDecompose of a matrix that takes in account zoom too
                      Point(options.scaleX, options.scaleY))
                  .scalarMultiply(strokeWidth);
      size =
          bbox.add(stroke).scalarAdd(borderScaleFactor).scalarAdd(padding * 2);
    } else {
      size = $calculateCurrentDimensions().scalarAdd(borderScaleFactor);
    }
    $drawBorders(ctx, size, styleOverride);
  }

  /// Draws lines from a borders of an object's bounding box to controls that have `withConnection` property set.
  /// Requires public properties: width, height
  /// Requires public options: padding, borderColor
  /// @param {CanvasRenderingContext2D} ctx Context to draw on
  /// @param {Point} size object size x = width, y = height
  void drawControlsConnectingLines(
    web.CanvasRenderingContext2D ctx,
    Point size,
  ) {
    var shouldStroke = false;

    ctx.beginPath();
    forEachControl((control, key, fabricObject) {
      // in this moment, the ctx is centered on the object.
      // width and height of the above function are the size of the bbox.
      if (control.withConnection &&
          control.getVisibility(this as FabricObject, key)) {
        // reset movement for each control
        shouldStroke = true;
        ctx.moveTo(control.x * size.x, control.y * size.y);
        ctx.lineTo(
          control.x * size.x + control.offsetX,
          control.y * size.y + control.offsetY,
        );
      }
    });
    if (shouldStroke) ctx.stroke();
  }

  /// Draws corners of an object's bounding box.
  /// Requires public properties: width, height
  /// Requires public options: cornerSize, padding
  /// Be aware that since fabric 6.0 this function does not call setCoords anymore.
  /// setCoords needs to be called manually if the object of which we are rendering controls
  /// is outside the standard selection and transform process.
  /// @param {CanvasRenderingContext2D} ctx Context to draw on
  /// @param {ControlRenderingStyleOverride} styleOverride object to override the object style
  void drawControls(
    web.CanvasRenderingContext2D ctx, [
    ControlRenderingStyleOverride? styleOverride,
  ]) {
    ctx.save();
    final retinaScaling = getCanvasRetinaScaling();
    final options = <String, dynamic>{
      'cornerStrokeColor': cornerStrokeColor,
      'cornerDashArray': cornerDashArray,
      'cornerColor': cornerColor,
      ...?styleOverride,
    };
    ctx.setTransform(retinaScaling.toJS, 0, 0, retinaScaling, 0, 0);
    ctx.strokeStyle =
        ctx.fillStyle = ((options['cornerColor'] ?? '') as String).toJS;
    if (!transparentCorners) {
      ctx.strokeStyle = ((options['cornerStrokeColor'] ?? '') as String).toJS;
    }
    $setLineDash(ctx, toDoubleListOrNull(options['cornerDashArray']));
    forEachControl((control, key, fabricObject) {
      if (control.getVisibility(this as FabricObject, key)) {
        final p = oCoords[key]!;
        control.render(ctx, p.x, p.y, options, this as FabricObject);
      }
    });
    ctx.restore();
  }

  /// Returns true if the specified control is visible, false otherwise.
  /// @param {string} controlKey The key of the control. Possible values are usually 'tl', 'tr', 'br', 'bl', 'ml', 'mt', 'mr', 'mb', 'mtr',
  /// but since the control api allow for any control name, can be any string.
  /// @returns {boolean} true if the specified control is visible, false otherwise
  bool isControlVisible(String controlKey) {
    return controls[controlKey] != null &&
        controls[controlKey]!.getVisibility(this as FabricObject, controlKey);
  }

  /// Sets the visibility of the specified control.
  /// please do not use.
  /// @param {String} controlKey The key of the control. Possible values are 'tl', 'tr', 'br', 'bl', 'ml', 'mt', 'mr', 'mb', 'mtr'.
  /// but since the control api allow for any control name, can be any string.
  /// @param {Boolean} visible true to set the specified control visible, false otherwise
  /// @todo discuss this overlap of priority here with the team. Andrea Bogazzi for details
  void setControlVisible(String controlKey, bool visible) {
    $controlsVisibility ??= <String, bool>{};
    $controlsVisibility![controlKey] = visible;
  }

  /// Sets the visibility state of object controls, this is just a bulk option for setControlVisible;
  /// @param {Record<string, boolean>} [options] with an optional key per control
  /// example: {Boolean} [options.bl] true to enable the bottom-left control, false to disable it
  void setControlsVisibility([Map<String, bool> options = const {}]) {
    options.forEach(
        (controlKey, visibility) => setControlVisible(controlKey, visibility));
  }

  /// Clears the canvas.contextTop in a specific area that corresponds to the object's bounding box
  /// that is in the canvas.contextContainer.
  /// This function is used to clear pieces of contextTop where we render ephemeral effects on top of the object.
  /// Example: blinking cursor text selection, drag effects.
  /// @todo discuss swapping restoreManually with a renderCallback, but think of async issues
  /// @param {Boolean} [restoreManually] When true won't restore the context after clear, in order to draw something else.
  /// @return {CanvasRenderingContext2D|undefined} canvas.contextTop that is either still transformed
  /// with the object transformMatrix, or restored to neutral transform
  web.CanvasRenderingContext2D? clearContextTop(
      [bool restoreManually = false]) {
    final canvas = this.canvas;
    if (canvas == null) {
      return null;
    }
    if (canvas is! Canvas) {
      // TS: StaticCanvas has no contextTop
      return null;
    }
    final web.CanvasRenderingContext2D? ctx = canvas.contextTop;
    if (ctx == null) {
      return null;
    }
    final v = canvas.viewportTransform;
    ctx.save();
    ctx.transform(v[0], v[1], v[2], v[3], v[4], v[5]);
    transform(ctx);
    // we add 4 pixel, to be sure to do not leave any pixel out
    final width = this.width + 4, height = this.height + 4;
    ctx.clearRect(-width / 2, -height / 2, width, height);

    if (!restoreManually) ctx.restore();
    return ctx;
  }

  /// This callback function is called every time _discardActiveObject or _setActiveObject
  /// try to to deselect this object. If the function returns true, the process is cancelled
  /// @param {Object} [_options] options sent from the upper functions
  /// @param {TPointerEvent} [options.e] event if the process is generated by an event
  /// @param {FabricObject} [options.object] next object we are setting as active, and reason why
  /// this is being deselected
  bool onDeselect([Map<String, dynamic>? options]) {
    // implemented by sub-classes, as needed.
    return false;
  }

  /// This callback function is called every time _discardActiveObject or _setActiveObject
  /// try to to select this object. If the function returns true, the process is cancelled
  /// @param {Object} [_options] options sent from the upper functions
  /// @param {Event} [_options.e] event if the process is generated by an event
  bool onSelect([Map<String, dynamic>? options]) {
    // implemented by sub-classes, as needed.
    return false;
  }

  /// Override to customize Drag behavior
  /// Fired from {@link Canvas#_onMouseMove}
  /// @returns true in order for the window to start a drag session
  bool shouldStartDragging(TPointerEvent e) {
    return false;
  }

  /// Override to customize Drag behavior\
  /// Fired once a drag session has started
  /// @returns true to handle the drag event
  bool onDragStart(web.DragEvent e) {
    return false;
  }

  /// Override to customize drag and drop behavior
  /// @public
  /// @param {DragEvent} _e
  /// @returns {boolean} true if the object currently dragged can be dropped on the target
  bool canDrop(web.DragEvent e) {
    return false;
  }

  /// Override to customize drag and drop behavior
  /// render a specific effect when an object is the source of a drag event
  /// example: render the selection status for the part of text that is being dragged from a text object
  /// @public
  /// @param {DragEvent} _e
  void renderDragSourceEffect(web.DragEvent e) {
    // for subclasses
  }

  /// Override to customize drag and drop behavior
  /// render a specific effect when an object is the target of a drag event
  /// used to show that the underly object can receive a drop, or to show how the
  /// object will change when dropping. example: show the cursor where the text is about to be dropped
  /// @public
  /// @param {DragEvent} _e
  void renderDropTargetEffect(web.DragEvent e) {
    // for subclasses
  }
}
