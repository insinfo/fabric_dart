// Port of fabric.js `src/util/transform_matrix_removal.ts`.

import '../constants.dart';
import '../common_methods.dart' show toDoubleListOrNull;
import '../shapes/image.dart';
import '../shapes/object/fabric_object.dart';
import '../typedefs.dart';
import 'misc/matrix.dart';

/// TS: `FabricObject & { transformMatrix?: TMat2D }`.
/// In Dart the `transformMatrix` is read/written through the dynamic
/// property system (`getProperty('transformMatrix')`).
TMat2D? _getTransformMatrix(FabricObject object) =>
    toDoubleListOrNull(object.getProperty('transformMatrix'));

/// This function is an helper for svg import. it decompose the transformMatrix
/// and assign properties to object.
/// untransformed coordinates
/// @private
void _assignTransformMatrixProps(FabricObject object) {
  final transformMatrix = _getTransformMatrix(object);
  if (transformMatrix != null) {
    final d = qrDecompose(transformMatrix);
    object.flipX = false;
    object.flipY = false;
    object.set(SCALE_X, d.scaleX);
    object.set(SCALE_Y, d.scaleY);
    object.angle = d.angle;
    object.skewX = d.skewX;
    object.skewY = 0;
  }
}

/// This function is an helper for svg import. it removes the transform matrix
/// and set to object properties that fabricjs can handle
/// @private
/// @param {Object} preserveAspectRatioOptions
void removeTransformMatrixForSvgParsing(
  FabricObject object, [
  ParsedPAROffsets? preserveAspectRatioOptions,
]) {
  var center = object.$findCenterFromElement();
  final transformMatrix = _getTransformMatrix(object);
  if (transformMatrix != null) {
    _assignTransformMatrixProps(object);
    center = center.transform(transformMatrix);
  }
  // TS: `delete object.transformMatrix`
  object.setProperty('transformMatrix', null);
  object.extraProperties.remove('transformMatrix');
  if (preserveAspectRatioOptions != null) {
    object.scaleX *= preserveAspectRatioOptions.scaleX;
    object.scaleY *= preserveAspectRatioOptions.scaleY;
    if (object is FabricImage) {
      object.cropX = preserveAspectRatioOptions.cropX;
      object.cropY = preserveAspectRatioOptions.cropY;
    } else {
      object.setProperty('cropX', preserveAspectRatioOptions.cropX);
      object.setProperty('cropY', preserveAspectRatioOptions.cropY);
    }
    center.x += preserveAspectRatioOptions.offsetLeft;
    center.y += preserveAspectRatioOptions.offsetTop;
    object.width = preserveAspectRatioOptions.width;
    object.height = preserveAspectRatioOptions.height;
  }
  object.setPositionByOrigin(center, CENTER, CENTER);
}
