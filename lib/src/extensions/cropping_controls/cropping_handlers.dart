// Port of fabric.js `packages/cropping-controls/src/croppingHandlers.ts`.
//
// PORT NOTES:
// * TS functions declared with `this: X` take the `this` value as explicit
//   first parameter ([ghostScalePositionHandler] receives the [Control],
//   [renderGhostImage] receives the [FabricImage]), as in the core controls.
// * Event handlers ([cropPanMoveHandler]) receive the [FabricEvent] payload,
//   so they can be passed directly to `on`/`off`.
// * `image._element.width` is read dynamically from the DOM element (it can
//   be an image, a video or a canvas).

import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:math' as math;

import 'package:web/web.dart' as web;

import '../../controls/change_width.dart' as controls_utils
    show changeObjectWidth, changeObjectHeight;
import '../../controls/control.dart';
import '../../controls/util.dart' as controls_utils show getLocalPoint;
import '../../controls/wrap_with_fire_event.dart';
import '../../controls/wrap_with_fixed_anchor.dart';
import '../../event_type_defs.dart';
import '../../observable.dart';
import '../../point.dart';
import '../../shapes/image.dart';
import '../../shapes/object/fabric_object.dart';
import '../../typedefs.dart';
import '../../util/misc/cap_value.dart';
import '../../util/misc/matrix.dart';
import '../../util/misc/resolve_origin.dart';

/// TS `element.width` of an `HTMLImageElement | HTMLVideoElement | HTMLCanvasElement`.
double _elementWidth(ImageSource? element) =>
    ((element as JSObject).getProperty<JSNumber>('width'.toJS)).toDartDouble;

/// TS `element.height`.
double _elementHeight(ImageSource? element) =>
    ((element as JSObject).getProperty<JSNumber>('height'.toJS)).toDartDouble;

/// Wraps a handler to swap behavior based on flip state.
///
/// [axis]: `'flipX' | 'flipY'`.
TransformActionHandler withFlip(
  TransformActionHandler handler,
  TransformActionHandler flippedHandler,
  String axis,
) {
  return (eventData, transform, x, y) {
    if (transform.target.getProperty(axis) == true) {
      return flippedHandler(eventData, transform, x, y);
    }
    return handler(eventData, transform, x, y);
  };
}

/// Wraps corner handlers to swap both X and Y behavior based on flip state.
TransformActionHandler withCornerFlip(
  TransformActionHandler xHandler,
  TransformActionHandler xFlippedHandler,
  TransformActionHandler yHandler,
  TransformActionHandler yFlippedHandler,
) {
  return (eventData, transform, x, y) {
    final target = transform.target as FabricImage;
    final xResult = (target.flipX ? xFlippedHandler : xHandler)(
      eventData,
      transform,
      x,
      y,
    );
    final yResult = (target.flipY ? yFlippedHandler : yHandler)(
      eventData,
      transform,
      x,
      y,
    );
    return xResult || yResult;
  };
}

/// Wrap controlsUtils.changeObjectWidth with image constrains
bool changeImageWidth(
  TPointerEvent eventData,
  Transform transform,
  double x,
  double y,
) {
  final target = transform.target;
  final width = target.width;
  final image = target as FabricImage;
  final modified = controls_utils.changeObjectWidth(eventData, transform, x, y);
  final availableWidth = _elementWidth(image.$element) - image.cropX;
  if (modified) {
    if (image.width > availableWidth) {
      image.width = availableWidth;
    }
    if (image.width < 1) {
      image.width = 1;
    }
  }
  return width != image.width;
}

final TransformActionHandler changeCropWidth = wrapWithFireEvent(
  'CROPPING',
  wrapWithFixedAnchor(changeImageWidth),
);

/// Wrap controlsUtils.changeObjectHeight with image constrains
bool changeImageHeight(
  TPointerEvent eventData,
  Transform transform,
  double x,
  double y,
) {
  final target = transform.target;
  final height = target.height;
  final image = target as FabricImage;
  final modified =
      controls_utils.changeObjectHeight(eventData, transform, x, y);
  final availableHeight = _elementHeight(image.$element) - image.cropY;
  if (modified) {
    if (image.height > availableHeight) {
      image.height = availableHeight;
    }
    if (image.height < 1) {
      image.height = 1;
    }
  }
  return height != image.height;
}

final TransformActionHandler changeCropHeight = wrapWithFireEvent(
  'CROPPING',
  wrapWithFixedAnchor(changeImageHeight),
);

bool changeImageCropX(
  TPointerEvent eventData,
  Transform transform,
  double x,
  double y,
) {
  final target = transform.target;
  final image = target as FabricImage;
  final width = image.width, cropX = image.cropX;
  final modified = controls_utils.changeObjectWidth(eventData, transform, x, y);
  var newCropX = cropX + width - image.width;
  image.width = width;
  if (modified) {
    if (newCropX < 0) {
      newCropX = 0;
    }
    image.cropX = newCropX;
    // calculate new width on the base of how much crop we have now
    image.width += cropX - newCropX;
  }
  return newCropX != cropX;
}

bool changeImageCropY(
  TPointerEvent eventData,
  Transform transform,
  double x,
  double y,
) {
  final target = transform.target;
  final image = target as FabricImage;
  final height = image.height, cropY = image.cropY;
  final modified =
      controls_utils.changeObjectHeight(eventData, transform, x, y);
  var newCropY = cropY + height - image.height;
  image.height = height;
  if (modified) {
    if (newCropY < 0) {
      newCropY = 0;
    }
    image.cropY = newCropY;
    image.height += cropY - newCropY;
  }
  return newCropY != cropY;
}

final TransformActionHandler changeCropX = wrapWithFireEvent(
  'CROPPING',
  wrapWithFixedAnchor(changeImageCropX),
);

final TransformActionHandler changeCropY = wrapWithFireEvent(
  'CROPPING',
  wrapWithFixedAnchor(changeImageCropY),
);

/// A function to counter the move action and change cropX/cropY of an image
/// Keep the image steady, but moves it inside its own cropping rectangle
///
/// PORT NOTE: receives the `moving` event payload (TS `{ transform }`).
void cropPanMoveHandler(FabricEvent options) {
  final transform = options.transform as Transform;
  // this makes the image pan too fast.
  final target = transform.target, original = transform.original;
  final fabricImage = target as FabricImage;
  final p = Point(
    target.left - original.left,
    target.top - original.top,
  ).transform(
    invertTransform(
      createRotateMatrix(
          TComposeMatrixArgs(angle: fabricImage.getTotalAngle())),
    ),
  );
  var cropX = original.cropX! -
      (p.x / fabricImage.scaleX) * (fabricImage.flipX ? -1 : 1);
  var cropY = original.cropY! -
      (p.y / fabricImage.scaleY) * (fabricImage.flipY ? -1 : 1);
  final width = fabricImage.width,
      height = fabricImage.height,
      element = fabricImage.$element;
  if (cropX < 0) {
    cropX = 0;
  }
  if (cropY < 0) {
    cropY = 0;
  }
  if (cropX + width > _elementWidth(element)) {
    cropX = _elementWidth(element) - width;
  }
  if (cropY + height > _elementHeight(element)) {
    cropY = _elementHeight(element) - height;
  }
  fabricImage.cropX = cropX;
  fabricImage.cropY = cropY;
  fabricImage.left = original.left;
  fabricImage.top = original.top;
}

/// This position handler works only for this specific use case.
/// It does not support padding nor offset, and it reduces all possible positions
/// to the main 4 corners only.
/// Any position that is < 0 is the extreme left/top, the rest are right/bottom
///
/// PORT NOTE: TS `this: Control` is the explicit first parameter
/// ([ControlPositionHandlerWithThis], bound by `Control` when passed as
/// `positionHandler` option). [fabricObject] must be a [FabricImage].
Point ghostScalePositionHandler(
  Control control,
  Point dim, // currentDimension
  TMat2D finalMatrix,
  FabricObject fabricObject, [
  Control? currentControl,
]) {
  final image = fabricObject as FabricImage;
  final matrix = image.calcTransformMatrix();
  final vpt = image.getViewportTransform();
  final finalMatrix0 = multiplyTransformMatrices(vpt, matrix);

  final x = control.x < 0
      ? -image.width / 2 - image.cropX
      : _elementWidth(image.getElement()) - image.width / 2 - image.cropX;

  final y = control.y < 0
      ? -image.height / 2 - image.cropY
      : _elementHeight(image.getElement()) - image.height / 2 - image.cropY;
  return Point(x, y).transform(finalMatrix0);
}

double _calcScale(Point currentPoint, double height, double width) =>
    math.min((currentPoint.x / width).abs(), (currentPoint.y / height).abs());

double _flipNumericOrigin(double origin, bool flipped) =>
    flipped ? 1 - origin : origin;

// Reflects pointer position across object center when image is flipped.
// This compensates for the inverted local coordinate system.
// const reflectPointerForFlip = (
//   target: FabricImage,
//   x: number,
//   y: number,
// ): Point => {
//   if (!target.flipX && !target.flipY) {
//     return new Point(x, y);
//   }
//   const center = target.getCenterPoint();
//   return new Point(
//     target.flipX ? center.x - x : x,
//     target.flipY ? center.y - y : y,
//   );
// };

/// Action handler generator that handles scaling of an image in crop mode.
/// The goal is to keep the current bounding box steady.
/// So this action handler has its own calculations for a dynamic anchor point
TransformActionHandler scaleEquallyCropGenerator(double cx, double cy) =>
    (eventData, transform, x, y) {
      final target = transform.target as FabricImage;
      final element = target.getElement();
      final fullWidth = _elementWidth(element),
          fullHeight = _elementHeight(element);
      final remainderX = fullWidth - target.width - target.cropX;
      final remainderY = fullHeight - target.height - target.cropY;
      final anchorOriginX = _flipNumericOrigin(
        cx < 0 ? 1 + remainderX / target.width : -target.cropX / target.width,
        target.flipX,
      );
      final anchorOriginY = _flipNumericOrigin(
        cy < 0 ? 1 + remainderY / target.height : -target.cropY / target.height,
        target.flipY,
      );
      final constraint = target.translateToOriginPoint(
        target.getCenterPoint(),
        anchorOriginX,
        anchorOriginY,
      );

      final newPoint = controls_utils.getLocalPoint(
        transform,
        anchorOriginX,
        anchorOriginY,
        x,
        y,
      );

      final scale = _calcScale(newPoint, fullHeight, fullWidth);

      final scaleChangeX = scale / target.scaleX;
      final scaleChangeY = scale / target.scaleY;
      final scaledRemainderX = remainderX / scaleChangeX;
      final scaledRemainderY = remainderY / scaleChangeY;
      final newWidth = target.width / scaleChangeX;
      final newHeight = target.height / scaleChangeY;
      final newCropX = cx < 0
          ? fullWidth - newWidth - scaledRemainderX
          : target.cropX / scaleChangeX;
      final newCropY = cy < 0
          ? fullHeight - newHeight - scaledRemainderY
          : target.cropY / scaleChangeY;

      final boundsFailX =
          (cx < 0 ? scaledRemainderX : newCropX) + newWidth > fullWidth;
      final boundsFailY =
          (cy < 0 ? scaledRemainderY : newCropY) + newHeight > fullHeight;

      if (boundsFailX || boundsFailY) {
        return false;
      }

      target.scaleX = scale;
      target.scaleY = scale;
      target.width = newWidth;
      target.height = newHeight;
      target.cropX = newCropX;
      target.cropY = newCropY;
      final newAnchorOriginX = _flipNumericOrigin(
        cx < 0 ? 1 + scaledRemainderX / newWidth : -newCropX / newWidth,
        target.flipX,
      );
      final newAnchorOriginY = _flipNumericOrigin(
        cy < 0 ? 1 + scaledRemainderY / newHeight : -newCropY / newHeight,
        target.flipY,
      );

      target.setPositionByOrigin(
          constraint, newAnchorOriginX, newAnchorOriginY);
      return true;
    };

/// PORT NOTE: TS `this: FabricImage` is the explicit first parameter; the
/// second one is the `before:render` payload (TS `{ ctx }`).
void renderGhostImage(FabricImage fabricImage, FabricEvent options) {
  final ctx = options['ctx'] as web.CanvasRenderingContext2D;
  final element = fabricImage.$element!;
  final ghostX = -fabricImage.width / 2 - fabricImage.cropX;
  final ghostY = -fabricImage.height / 2 - fabricImage.cropY;

  final alpha = ctx.globalAlpha;
  ctx.globalAlpha *= 0.5;
  ctx.drawImage(element as web.CanvasImageSource, ghostX, ghostY);

  ctx.strokeStyle = fabricImage.borderColor.toJS;
  // we assume this.scaleX and this.scaleY are same in an image.
  // it is not common use case to stretch images, and if it is, and is brought up,
  // this border for the image needs to be drawn differently.
  ctx.lineWidth = fabricImage.borderScaleFactor / fabricImage.scaleX;
  ctx.strokeRect(
      ghostX, ghostY, _elementWidth(element), _elementHeight(element));

  ctx.globalAlpha = alpha;
}

/// Those are controls used to resize an image, similar to cropX,cropY,width,height
/// But they change the scale of an image to accomodate out of bounds resizing.
/// When resize comes back they scale the image back to what was before.
/// The memory effect for bounce back works for the same transform.
/// Once you mouseup, the bounce back is lost.
///
/// [axis]: `'x' | 'y'`.
TransformActionHandler _changeImageSizeWithAutoCoverGenerator(String axis) =>
    (eventData, transform, x, y) {
      final image = transform.target as FabricImage;
      final original = transform.original;

      final isX = axis == 'x';
      final isFlipped = isX ? image.flipX : image.flipY;
      final elementSize =
          isX ? _elementWidth(image.$element) : _elementHeight(image.$element);
      final crossElementSize =
          isX ? _elementHeight(image.$element) : _elementWidth(image.$element);
      // `originX`/`originY` are not always the string values they are typed as:
      // for controls with a custom name the canvas keeps the numeric anchor
      // returned by `Control#getTransformAnchorPoint()`, which resolveOrigin
      // also resolves to an offset from the center of the object.
      final isNegativeEdge =
          resolveOrigin(isX ? transform.originX : transform.originY) > 0;

      final initialSize = isX ? transform.width : transform.height;
      final initialCrossSize = isX ? transform.height : transform.width;
      final initialCrop = isX ? (original.cropX ?? 0) : (original.cropY ?? 0);
      final initialCrossCrop =
          isX ? (original.cropY ?? 0) : (original.cropX ?? 0);
      final initialScale = isX ? original.scaleX : original.scaleY;
      final initialCrossScale = isX ? original.scaleY : original.scaleX;

      final localPoint = controls_utils.getLocalPoint(
        transform,
        transform.originX,
        transform.originY,
        x,
        y,
      );

      final coordinate = isX ? localPoint.x : localPoint.y;
      final rawSize = isNegativeEdge ? -coordinate : coordinate;
      final requestedSize = math.max(10.0, rawSize / initialScale);

      final availableSize = isNegativeEdge == isFlipped
          ? elementSize - initialCrop
          : initialCrop + initialSize;

      void setImageProps(
        double size,
        double crossSize,
        double scale,
        double crop,
        double crossCrop,
      ) {
        if (isX) {
          image.width = size;
          image.height = crossSize;
          image.cropX = crop;
          image.cropY = crossCrop;
        } else {
          image.height = size;
          image.width = crossSize;
          image.cropY = crop;
          image.cropX = crossCrop;
        }
        image.scaleX = scale;
        image.scaleY = scale;
      }

      if (requestedSize <= availableSize) {
        final newCrop = isNegativeEdge == isFlipped
            ? initialCrop
            : math.max(0.0, initialCrop + initialSize - requestedSize);
        setImageProps(
          math.max(1.0, requestedSize),
          initialCrossSize,
          initialScale,
          newCrop,
          initialCrossCrop,
        );
      } else {
        final targetScaledSize = requestedSize * initialScale;
        final newScale = targetScaledSize / availableSize;

        final scaledCrossSize = initialCrossSize * initialCrossScale;
        final crossNaturalInView = scaledCrossSize / newScale;
        final newCrossSize = math.min(crossNaturalInView, crossElementSize);
        final crossCenter = initialCrossCrop + initialCrossSize / 2;
        final newCrossCrop = capValue(
          crossCenter - newCrossSize / 2,
          0,
          crossElementSize - newCrossSize,
        );

        setImageProps(
          availableSize,
          newCrossSize,
          newScale,
          isNegativeEdge == isFlipped ? initialCrop : 0,
          newCrossCrop,
        );
      }

      return true;
    };

final TransformActionHandler changeImageWidthWithAutoCover =
    _changeImageSizeWithAutoCoverGenerator('x');
final TransformActionHandler changeImageHeightWithAutoCover =
    _changeImageSizeWithAutoCoverGenerator('y');

final TransformActionHandler changeWidthAndScaleToCover = wrapWithFireEvent(
  'RESIZING',
  wrapWithFixedAnchor(changeImageWidthWithAutoCover),
);

final TransformActionHandler changeHeightAndScaleToCover = wrapWithFireEvent(
  'RESIZING',
  wrapWithFixedAnchor(changeImageHeightWithAutoCover),
);
