// Helpers to build the partial `Transform` objects that fabric.js specs create
// with `{ target, corner, originX, originY, ... } as Transform`.

import 'package:fabric_dart/src/event_type_defs.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:fabric_dart/src/util/misc/object_transforms.dart';

/// TS `{ target, corner, originX, originY, ...rest } as Transform`.
///
/// Fields that the TS literal leaves `undefined` get neutral values (`0`,
/// `false`, the target's current transform for `original`). `scaleX`,
/// `scaleY`, `skewX`, `skewY` default to the target values unless given.
Transform createPartialTransform(
  FabricObject target, {
  String corner = '',
  Object originX = 'left',
  Object originY = 'top',
  String? action,
  double? scaleX,
  double? scaleY,
  double? skewX,
  double? skewY,
  double? signX,
  double? signY,
}) =>
    Transform(
      target: target,
      action: action,
      corner: corner,
      scaleX: scaleX ?? target.scaleX,
      scaleY: scaleY ?? target.scaleY,
      skewX: skewX ?? target.skewX,
      skewY: skewY ?? target.skewY,
      offsetX: 0,
      offsetY: 0,
      originX: originX,
      originY: originY,
      ex: 0,
      ey: 0,
      lastX: 0,
      lastY: 0,
      theta: 0,
      width: target.width,
      height: target.height,
      shiftKey: false,
      altKey: false,
      original: TransformOriginal.fromMap(saveObjectTransform(target),
          originX: originX, originY: originY),
      signX: signX,
      signY: signY,
    );
