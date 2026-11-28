// Port of fabric.js `src/util/index.ts`.
//
// Barrel of the `util` namespace. Import it with a prefix:
// `import 'package:fabric_dart/src/util/index.dart' as util;`
//
// PORT NOTE: TS exports `lang_string` as the `string` namespace
// (`util.string.capitalize`) and `easing` as the `ease` namespace
// (`util.ease.easeInQuad`). Dart cannot re-export a library under a prefix, so
// those functions are exported flat (`util.capitalize`, `util.easeInQuad`).

export 'misc/cos.dart' show cos;
export 'misc/sin.dart' show sin;
export 'misc/vectors.dart'
    show
        rotateVector,
        createVector,
        calcAngleBetweenVectors,
        getUnitVector,
        calcVectorRotation,
        crossProduct,
        dotProduct,
        getOrthonormalVector,
        isBetweenVectors,
        magnitude;
export 'misc/radians_degrees_conversion.dart'
    show degreesToRadians, radiansToDegrees;
export 'misc/project_stroke/index.dart';
export 'misc/matrix.dart'
    show
        TComposeMatrixArgs,
        TQrDecomposeOut,
        TRotateMatrixArgs,
        TScaleMatrixArgs,
        TTranslateMatrixArgs,
        transformPoint,
        invertTransform,
        composeMatrix,
        qrDecompose,
        createTranslateMatrix,
        createRotateMatrix,
        createScaleMatrix,
        createSkewXMatrix,
        createSkewYMatrix,
        calcDimensionsMatrix,
        multiplyTransformMatrices,
        multiplyTransformMatrixArray,
        isIdentityMatrix;
export 'misc/text_styles.dart'
    show TextStyleArray, stylesFromArray, stylesToArray, hasStyleChanged;
export 'misc/dom.dart'
    show
        createCanvasElement,
        createImage,
        copyCanvasElement,
        toDataURL,
        toBlob;
export 'misc/to_fixed.dart' show toFixed;
export 'misc/svg_parsing.dart'
    show parsePreserveAspectRatioAttribute, parseUnit, getSvgAttributes;
export 'misc/svg_export.dart' show matrixToSVG;
export 'misc/group_svg_elements.dart' show groupSVGElements;
export 'misc/find_scale_to.dart' show findScaleToFit, findScaleToCover;
export 'misc/cap_value.dart' show capValue;
export 'misc/resolve_origin.dart' show resolveOrigin;
export 'misc/object_transforms.dart'
    show
        saveObjectTransform,
        resetObjectTransform,
        addTransformToObject,
        applyTransformToObject,
        removeTransformFromObject,
        sizeAfterTransform;
export 'misc/bounding_box_from_points.dart' show makeBoundingBoxFromPoints;
export 'misc/plane_change.dart'
    show
        calcPlaneChangeMatrix,
        sendPointToPlane,
        sendVectorToPlane,
        sendObjectToPlane;
// TS: `export * as string from './lang_string'`
export 'lang_string.dart' show capitalize, escapeXml, graphemeSplit;
export 'misc/object_enlive.dart'
    show
        EnlivenObjectOptions,
        LoadImageOptions,
        loadImage,
        enlivenObjects,
        enlivenObjectEnlivables;
export 'misc/pick.dart' show pick;
export 'path/typedefs.dart';
export 'path/index.dart'
    show
        joinPath,
        parsePath,
        makePathSimpler,
        getSmoothPathFromPoints,
        getPathSegmentsInfo,
        getBoundsOfCurve,
        getPointOnPath,
        transformPath,
        getRegularPolygonPath;
export 'dom_event.dart' show isTouchEvent, getPointer;
export 'misc/is_transparent.dart' show isTransparent;
export 'misc/merge_clip_paths.dart' show mergeClipPaths;
export 'animation/index.dart';
// TS: `export * as ease from './animation/easing'`
export 'animation/easing.dart';
export 'animation/animation_frame_provider.dart'
    show requestAnimFrame, cancelAnimFrame;
export 'internals/remove_from_array.dart' show removeFromArray;
export 'internals/get_random_int.dart' show getRandomInt;

// for test compatibility. We don't want to export it
export 'transform_matrix_removal.dart' show removeTransformMatrixForSvgParsing;
