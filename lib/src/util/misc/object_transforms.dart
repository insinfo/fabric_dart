// Port of fabric.js `src/util/misc/objectTransforms.ts`.

import '../../constants.dart';
import '../../point.dart';
import '../../shapes/object/object.dart';
import '../../typedefs.dart';
import 'bounding_box_from_points.dart';
import 'matrix.dart';

/// given an object and a transform, apply the inverse transform to the object,
/// this is equivalent to remove from that object that transformation, so that
/// added in a space with the removed transform, the object will be the same as before.
/// Removing from an object a transform that scale by 2 is like scaling it by 1/2.
/// Removing from an object a transform that rotate by 30deg is like rotating by 30deg
/// in the opposite direction.
/// This util is used to add objects inside transformed groups or nested groups.
/// @param {FabricObject} object the object you want to transform
/// @param {TMat2D} transform the destination transform
void removeTransformFromObject(BaseFabricObject object, TMat2D transform) {
  final inverted = invertTransform(transform),
      finalTransform = multiplyTransformMatrices(
        inverted,
        object.calcOwnMatrix(),
      );
  applyTransformToObject(object, finalTransform);
}

/// given an object and a transform, apply the transform to the object.
/// this is equivalent to change the space where the object is drawn.
/// Adding to an object a transform that scale by 2 is like scaling it by 2.
/// This is used when removing an object from an active selection for example.
/// @param {FabricObject} object the object you want to transform
/// @param {Array} transform the destination transform
void addTransformToObject(BaseFabricObject object, TMat2D transform) =>
    applyTransformToObject(
      object,
      multiplyTransformMatrices(transform, object.calcOwnMatrix()),
    );

/// discard an object transform state and apply the one from the matrix.
/// @param {FabricObject} object the object you want to transform
/// @param {Array} transform the destination transform
void applyTransformToObject(BaseFabricObject object, TMat2D transform) {
  final decomposed = qrDecompose(transform),
      center = Point(decomposed.translateX, decomposed.translateY);
  object.flipX = false;
  object.flipY = false;
  // TS: `Object.assign(object, otherOptions)` (angle, skewX, skewY)
  object.assign({
    'angle': decomposed.angle,
    'skewX': decomposed.skewX,
    'skewY': decomposed.skewY,
  });
  object.set({'scaleX': decomposed.scaleX, 'scaleY': decomposed.scaleY});
  object.setPositionByOrigin(center, CENTER, CENTER);
}

/// reset an object transform state to neutral. Top and left are not accounted for
/// @param  {FabricObject} target object to transform
void resetObjectTransform(BaseFabricObject target) {
  target.scaleX = 1;
  target.scaleY = 1;
  target.skewX = 0;
  target.skewY = 0;
  target.flipX = false;
  target.flipY = false;
  target.rotate(0);
}

/// Extract Object transform values
/// @param  {FabricObject} target object to read from
/// @return {Object} Components of transform
Map<String, dynamic> saveObjectTransform(BaseFabricObject target) => {
      'scaleX': target.scaleX,
      'scaleY': target.scaleY,
      'skewX': target.skewX,
      'skewY': target.skewY,
      'angle': target.angle,
      'left': target.left,
      'flipX': target.flipX,
      'flipY': target.flipY,
      'top': target.top,
    };

/// given a width and height, return the size of the bounding box
/// that can contains the box with width/height with applied transform.
/// Use to calculate the boxes around objects for controls.
/// @param {Number} width
/// @param {Number} height
/// @param {TMat2D} t
/// @returns {Point} size
Point sizeAfterTransform(num width, num height, TMat2D t) {
  final dimX = width / 2,
      dimY = height / 2,
      points = [
        Point(-dimX, -dimY),
        Point(dimX, -dimY),
        Point(-dimX, dimY),
        Point(dimX, dimY),
      ].map((p) => p.transform(t)).toList(),
      bbox = makeBoundingBoxFromPoints(points);
  return Point(bbox.width, bbox.height);
}
